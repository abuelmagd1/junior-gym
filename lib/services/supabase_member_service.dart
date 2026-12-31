import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/phone_number.dart';
import '../models/deleted_member.dart';
import '../models/enums.dart';
import '../models/member.dart';
import '../models/subscription.dart';
import 'member_service.dart';

/// Talks to Postgres through Supabase. Every query below is scoped by the
/// database's Row-Level Security policies based on the authenticated user's
/// row in `profiles` - NOT by anything this class decides. A junior account
/// calling `getMembers(gender: Gender.male)` gets an empty list back from
/// Postgres itself, not from a client-side filter here.
///
/// Reading strategy: members are fetched together with their subscriptions
/// in ONE request per page (PostgREST resource embedding). This replaces the
/// old "second query with every member id in the URL" approach, which broke
/// once the URL got too long and silently lost rows beyond the server's
/// per-request row cap.
class SupabaseMemberService implements MemberService {
  SupabaseMemberService(this._client);
  final SupabaseClient _client;

  // PostgREST returns at most 1000 rows per request by default, so lists
  // are read page by page until a short page comes back.
  static const int _pageSize = 1000;
  static const String _memberSelect = '*, subscriptions(*)';

  String _genderValue(Gender gender) => gender == Gender.male ? 'male' : 'female';

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Member _memberFromRow(Map<String, dynamic> row) {
    final rawHistory = (row['subscriptions'] as List?) ?? const [];
    final history = rawHistory
        .map((r) => _subscriptionFromRow(r as Map<String, dynamic>))
        .toList();

    // The server already orders the embedded rows by start_date, but the
    // "current subscription" is defined as the LAST item, so make that
    // guarantee here too. Dart's List.sort is not stable, so the original
    // position is used as the tie-breaker.
    final indexed = <MapEntry<int, Subscription>>[
      for (var i = 0; i < history.length; i++) MapEntry(i, history[i]),
    ]..sort((a, b) {
        final byDate = a.value.startDate.compareTo(b.value.startDate);
        return byDate != 0 ? byDate : a.key.compareTo(b.key);
      });

    return Member(
      id: row['id'] as String,
      fullName: row['full_name'] as String,
      whatsAppNumber: row['whatsapp_number'] as String,
      gender: row['gender'] == 'male' ? Gender.male : Gender.female,
      // timestamptz arrives as UTC; convert so a member added at 00:30 local
      // time is not shown (or counted in statistics) on the previous day.
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      subscriptionHistory: indexed.map((e) => e.value).toList(),
    );
  }

  Subscription _subscriptionFromRow(Map<String, dynamic> row) {
    return Subscription(
      id: row['id'] as String,
      startDate: DateTime.parse(row['start_date'] as String),
      duration: _durationFromMonths(row['duration_months'] as int),
      endDate: DateTime.parse(row['end_date'] as String),
    );
  }

  SubscriptionDuration _durationFromMonths(int months) {
    switch (months) {
      case 1:
        return SubscriptionDuration.oneMonth;
      case 3:
        return SubscriptionDuration.threeMonths;
      case 6:
        return SubscriptionDuration.sixMonths;
      case 12:
        return SubscriptionDuration.oneYear;
      default:
        throw StateError('Unexpected duration_months: $months');
    }
  }

  /// Reads every page of a query. [buildPage] must build a FRESH query for
  /// the given inclusive row range (query builders are single-use).
  Future<List<Map<String, dynamic>>> _fetchAll(
      dynamic Function(int from, int to) buildPage) async {
    final all = <Map<String, dynamic>>[];
    var from = 0;
    while (true) {
      final raw = await buildPage(from, from + _pageSize - 1);
      final page = (raw as List).cast<Map<String, dynamic>>();
      all.addAll(page);
      if (page.length < _pageSize) break;
      from += _pageSize;
    }
    return all;
  }

  Future<Member> _getMember(String memberId) async {
    final row = await _client
        .from('members')
        .select(_memberSelect)
        .eq('id', memberId)
        .order('start_date', ascending: true, referencedTable: 'subscriptions')
        .order('created_at', ascending: true, referencedTable: 'subscriptions')
        .single();
    return _memberFromRow(row);
  }

  @override
  Future<List<Member>> getMembers({Gender? gender}) async {
    final rows = await _fetchAll((from, to) {
      var query = _client.from('members').select(_memberSelect);
      if (gender != null) {
        query = query.eq('gender', _genderValue(gender));
      }
      return query
          .order('created_at', ascending: false)
          .order('id')
          .order('start_date', ascending: true, referencedTable: 'subscriptions')
          .order('created_at', ascending: true, referencedTable: 'subscriptions')
          .range(from, to);
    });
    return rows.map(_memberFromRow).toList();
  }

  @override
  Future<List<Member>> searchMembers(String query, {Gender? gender}) async {
    // The text goes into a PostgREST filter string, where , ( ) " \ have a
    // special meaning and % _ * act as wildcards. Remove them so a stray
    // character in the search box can never break (or reshape) the filter.
    // Digits typed on an Arabic keyboard (٠-٩) are converted first, otherwise
    // searching a stored number with them could never match.
    final term = PhoneNumber.normalizeDigits(query)
        .replaceAll(RegExp(r'[,()"\\%_*]'), ' ')
        .trim();
    if (term.isEmpty) return [];

    // Matches on name OR WhatsApp number - a receptionist often has a
    // phone number in hand before a name.
    // A number typed the way people say it (0100...) must find the stored
    // +20100... - names are searched exactly as typed.
    final looksNumeric = RegExp(r'^[0-9+\-\s().]+$').hasMatch(term);
    final numberTerm = looksNumeric ? PhoneNumber.searchDigits(term) : term;
    final phoneTerm = numberTerm.isEmpty ? term : numberTerm;

    final rows = await _fetchAll((from, to) {
      var q = _client
          .from('members')
          .select(_memberSelect)
          .or('full_name.ilike.%$term%,whatsapp_number.ilike.%$phoneTerm%');
      if (gender != null) {
        q = q.eq('gender', _genderValue(gender));
      }
      return q
          .order('full_name')
          .order('id')
          .order('start_date', ascending: true, referencedTable: 'subscriptions')
          .order('created_at', ascending: true, referencedTable: 'subscriptions')
          .range(from, to);
    });
    return rows.map(_memberFromRow).toList();
  }

  @override
  Future<Member> addMember({
    required String fullName,
    required String whatsAppNumber,
    required Gender gender,
    required DateTime startDate,
    required SubscriptionDuration duration,
  }) async {
    if (_client.auth.currentUser == null) {
      throw StateError('Your session has expired. Please sign in again.');
    }

    // One database transaction: the member and the first subscription are
    // created together or not at all. If the gender is not allowed for this
    // account, Postgres rejects the insert (RLS) - this method does not
    // "trust" the gender argument.
    final created = await _client.rpc('create_member_with_subscription', params: {
      'p_full_name': fullName,
      'p_whatsapp_number': whatsAppNumber,
      'p_gender': _genderValue(gender),
      'p_start_date': _dateOnly(startDate),
      'p_duration_months': duration.months,
    });
    final row = (created is List ? created.first : created) as Map<String, dynamic>;
    return _getMember(row['id'] as String);
  }

  @override
  Future<Member> updateMember({
    required String memberId,
    required String fullName,
    required String whatsAppNumber,
  }) async {
    // Deliberately never touches `gender` - changing a member's gender
    // after creation isn't a supported business operation.
    // `.select().single()` makes a silently-rejected update (0 rows) throw
    // instead of pretending it worked.
    await _client
        .from('members')
        .update({'full_name': fullName, 'whatsapp_number': whatsAppNumber})
        .eq('id', memberId)
        .select('id')
        .single();
    return _getMember(memberId);
  }

  @override
  Future<Member> renewSubscription({
    required String memberId,
    required DateTime startDate,
    required SubscriptionDuration duration,
    DateTime? expectedCurrentEndDate,
  }) async {
    try {
      // The duplicate-renewal check runs INSIDE the database function,
      // under a per-member lock, so two taps / two devices cannot both pass.
      await _client.rpc('create_subscription', params: {
        'p_member_id': memberId,
        'p_start_date': _dateOnly(startDate),
        'p_duration_months': duration.months,
        if (expectedCurrentEndDate != null)
          'p_expected_end_date': _dateOnly(expectedCurrentEndDate),
      });
    } on PostgrestException catch (e) {
      if (e.message.contains('duplicate_renewal')) {
        throw DuplicateRenewalException(
            'This subscription was already renewed - refresh and try again.');
      }
      rethrow;
    }
    return _getMember(memberId);
  }

  @override
  Future<void> softDeleteMember(String memberId) async {
    await _client.rpc('soft_delete_member', params: {'p_member_id': memberId});
  }

  @override
  Future<Member> updateSubscription({
    required String memberId,
    required String subscriptionId,
    required DateTime startDate,
    required SubscriptionDuration duration,
  }) async {
    await _client.rpc('update_subscription', params: {
      'p_subscription_id': subscriptionId,
      'p_start_date': _dateOnly(startDate),
      'p_duration_months': duration.months,
    });
    return _getMember(memberId);
  }

  @override
  Future<Member> deleteSubscription({
    required String memberId,
    required String subscriptionId,
  }) async {
    await _client.rpc('delete_subscription', params: {'p_subscription_id': subscriptionId});
    return _getMember(memberId);
  }

  @override
  Future<List<DeletedMember>> getDeletedMembers() async {
    final rows = await _client.rpc('list_deleted_members');
    return (rows as List)
        .map((r) => DeletedMember.fromRow(r as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> restoreMember(String memberId) async {
    await _client.rpc('restore_member', params: {'p_member_id': memberId});
  }

  @override
  Future<void> purgeMember(String memberId) async {
    await _client.rpc('purge_member', params: {'p_member_id': memberId});
  }
}
