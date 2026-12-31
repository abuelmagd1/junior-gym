import '../models/enums.dart';
import '../models/deleted_member.dart';
import '../models/member.dart';

/// UI depends only on this contract — never on a data source directly.
///
/// IMPORTANT (see AUDIT.md #2): [getMembers] and [searchMembers] accept an
/// optional [gender] filter that implementations must apply AT THE QUERY
/// LEVEL, not by fetching everything and filtering in Dart. For
/// [SupabaseMemberService] this filter is redundant-but-harmless on top of
/// RLS (RLS is what actually enforces the boundary for a junior account);
/// for men/women screens it's also just the efficient way to ask.
abstract class MemberService {
  Future<List<Member>> getMembers({Gender? gender});
  Future<List<Member>> searchMembers(String query, {Gender? gender});

  Future<Member> addMember({
    required String fullName,
    required String whatsAppNumber,
    required Gender gender,
    required DateTime startDate,
    required SubscriptionDuration duration,
  });

  /// Edits a member's name/phone. Deliberately does NOT take a gender
  /// parameter — gender is fixed at creation, matching the business rule
  /// that a junior can never turn a female member into a male one (and a
  /// super_junior editing gender isn't a supported operation either).
  Future<Member> updateMember({
    required String memberId,
    required String fullName,
    required String whatsAppNumber,
  });

  /// [expectedCurrentEndDate] is an idempotency guard (AUDIT.md #4): the
  /// caller passes the end date it last saw for this member's current
  /// subscription. If another renewal already landed in between (e.g. a
  /// double-tap that fired two requests), the end date on record will have
  /// moved and this call throws instead of silently creating a duplicate
  /// overlapping period.
  Future<Member> renewSubscription({
    required String memberId,
    required DateTime startDate,
    required SubscriptionDuration duration,
    DateTime? expectedCurrentEndDate,
  });

  Future<void> softDeleteMember(String memberId);

  /// Super Junior only: correct a subscription's start date / duration. The
  /// end date is recomputed by the database with the same rule as renewal.
  Future<Member> updateSubscription({
    required String memberId,
    required String subscriptionId,
    required DateTime startDate,
    required SubscriptionDuration duration,
  });

  /// Super Junior only: remove one subscription record. If it was the latest,
  /// the previous one becomes the member's current subscription.
  Future<Member> deleteSubscription({
    required String memberId,
    required String subscriptionId,
  });

  /// Super Junior only: members that were deleted, newest deletion first.
  Future<List<DeletedMember>> getDeletedMembers();

  /// Super Junior only: bring a deleted member back.
  Future<void> restoreMember(String memberId);

  /// Super Junior only: erase an ALREADY-deleted member and all their
  /// subscriptions for good. Cannot be undone.
  Future<void> purgeMember(String memberId);
}

class DuplicateRenewalException implements Exception {
  final String message;
  DuplicateRenewalException(this.message);
  @override
  String toString() => message;
}
