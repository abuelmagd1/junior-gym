import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/authorization.dart';
import '../models/managed_user.dart';

/// Thrown by [UserManagementService] with a message that's already safe to
/// show directly in the UI (mirrors the server's own validation or
/// authorization message - never a raw stack trace).
class UserManagementException implements Exception {
  final String message;
  UserManagementException(this.message);
  @override
  String toString() => message;
}

/// Thrown when the change would leave the system without any active
/// super_junior (changing a role, disabling, or deleting the last one).
/// The database and the Edge Functions refuse it; the screen shows a
/// localized message for it.
class LastSuperJuniorException implements Exception {
  const LastSuperJuniorException();
}

/// Every call here is defense-in-depth, not the actual boundary - the real
/// enforcement is server-side:
/// - [listUsers] calls the `list_profiles()` Postgres function, which itself
///   returns nothing unless the CALLER is already a super_junior.
/// - [setRole] / [setDisabled] are plain updates to `profiles`, allowed only
///   by the `profiles_update_super_junior_only` RLS policy and checked by the
///   `profiles_guard_update` trigger.
/// - [createUser], [updateEmail], [setPassword] and [deleteUser] call Edge
///   Functions, the only place allowed to hold the service_role key needed to
///   touch a login. That key never ships inside this app, and each function
///   re-checks that the caller is an active super_junior.
///
/// Passwords cannot be read back by anyone - Supabase stores only a hash.
/// [setPassword] is how a Super Junior gives an employee access again.
class UserManagementService {
  UserManagementService(this._client);
  final SupabaseClient _client;

  Future<List<ManagedUser>> listUsers() async {
    final rows = await _client.rpc('list_profiles');
    return (rows as List).map((r) {
      final map = r as Map<String, dynamic>;
      return ManagedUser(
        id: map['id'] as String,
        fullName: map['full_name'] as String,
        email: map['email'] as String,
        role: AppRole.fromDb(map['role'] as String),
        disabled: map['disabled'] as bool,
        createdAt: DateTime.parse(map['created_at'] as String),
      );
    }).toList();
  }

  Future<void> setRole(String userId, AppRole role) {
    return _translateGuardErrors(() async {
      // select().single() makes an update that RLS silently turned into
      // "0 rows" throw, instead of the screen announcing a success.
      await _client.from('profiles').update({
        'role': role == AppRole.superJunior ? 'super_junior' : 'junior',
      }).eq('id', userId).select('id').single();
    });
  }

  Future<void> setDisabled(String userId, bool disabled) {
    return _translateGuardErrors(() async {
      await _client
          .from('profiles')
          .update({'disabled': disabled})
          .eq('id', userId)
          .select('id')
          .single();
    });
  }

  Future<void> _translateGuardErrors(Future<void> Function() action) async {
    try {
      await action();
    } on PostgrestException catch (e) {
      if (e.message.contains('last_super_junior')) {
        throw const LastSuperJuniorException();
      }
      rethrow;
    }
  }

  Future<void> createUser({
    required String email,
    required String password,
    required String fullName,
    required AppRole role,
  }) {
    return _invoke('create-user', {
      'email': email,
      'password': password,
      'fullName': fullName,
      'role': role == AppRole.superJunior ? 'super_junior' : 'junior',
    });
  }

  Future<void> updateEmail({required String userId, required String email}) {
    return _invoke('manage-user', {
      'action': 'update_email',
      'userId': userId,
      'email': email,
    });
  }

  Future<void> setPassword({required String userId, required String password}) {
    return _invoke('manage-user', {
      'action': 'set_password',
      'userId': userId,
      'password': password,
    });
  }

  /// Permanently deletes the login and its profile. Members and
  /// subscriptions the account created are kept.
  Future<void> deleteUser(String userId) {
    return _invoke('manage-user', {'action': 'delete', 'userId': userId});
  }

  Future<void> _invoke(String function, Map<String, dynamic> body) async {
    try {
      final res = await _client.functions.invoke(function, body: body);
      // Some functions answer 200 with an error body instead of a 4xx/5xx.
      final data = res.data;
      if (data is Map && data['error'] != null) throw _exceptionFor(data);
    } on FunctionException catch (e) {
      // supabase_flutter THROWS for any non-2xx answer, so the server's real
      // reason has to be read from the exception.
      throw _exceptionFor(e.details, status: e.status);
    }
  }

  Exception _exceptionFor(dynamic details, {int? status}) {
    if (details is Map) {
      if (details['code'] == 'last_super_junior') {
        return const LastSuperJuniorException();
      }
      final message = details['error'] ?? details['message'];
      if (message is String && message.isNotEmpty) {
        return UserManagementException(message);
      }
    }
    return UserManagementException(
        'Could not complete the request${status != null ? ' (error $status)' : ''}.');
  }
}
