import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/authorization.dart';

class AppSession {
  final String userId;
  final String fullName;
  final AppRole role;
  const AppSession(
      {required this.userId, required this.fullName, required this.role});

  Authorization get authorization => Authorization(role);
}

/// Thrown when the Supabase Auth credentials are valid but the account's
/// `profiles.disabled` flag is set. Kept distinct from a generic sign-in
/// failure so the UI can show a specific, honest message instead of
/// "incorrect email or password".
class AccountDisabledException implements Exception {}

/// Thrown when the login exists in Supabase Auth but has no usable
/// `profiles` row (or an unknown role). Previously `.single()` turned this
/// into a raw database error that the login screen reported as "wrong
/// password".
class AccountNotProvisionedException implements Exception {}

enum SignInFailure { invalidCredentials, network, rateLimited }

/// The only error type [AuthService.signIn] throws for a failed attempt
/// (besides the two account exceptions above), so the UI never has to
/// import or interpret Supabase/auth types.
class SignInException implements Exception {
  final SignInFailure failure;
  const SignInException(this.failure);
}

/// Wraps Supabase auth. The role is NEVER trusted from anything cached on
/// the client between sessions - it's re-fetched from `profiles` (via RLS,
/// scoped to `id = auth.uid()`) every time a session starts, so a stale or
/// tampered local value can't grant access it shouldn't.
class AuthService {
  AuthService(this._client);
  final SupabaseClient _client;

  /// True when the Supabase client is holding a stored login, whether or
  /// not the server could be reached to confirm it.
  bool get hasStoredSession => _client.auth.currentSession != null;

  /// Fires whenever the auth session ends for ANY reason: an explicit
  /// sign-out, a refresh token the server rejected, a session revoked
  /// elsewhere. The app listens so it can drop back to the login screen
  /// instead of showing an "authenticated" UI whose every query returns
  /// nothing.
  Stream<void> get onSignedOut => _client.auth.onAuthStateChange
      .where((state) => state.event == AuthChangeEvent.signedOut)
      .map<void>((_) {});

  /// Returns the resumed session, or `null` when there is nothing usable to
  /// resume (no login, or an account that is disabled / not provisioned -
  /// those are signed out here). THROWS when the server can't be reached,
  /// so the caller can offer a retry instead of a needless re-login.
  Future<AppSession?> currentSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    try {
      return await _loadSession(user.id);
    } on AccountDisabledException {
      await _signOutQuietly();
      return null;
    } on AccountNotProvisionedException {
      await _signOutQuietly();
      return null;
    }
  }

  Future<AppSession> signIn(
      {required String email, required String password}) async {
    final AuthResponse res;
    try {
      res = await _client.auth
          .signInWithPassword(email: email, password: password);
    } on AuthException catch (e) {
      final status = int.tryParse(e.statusCode ?? '');
      if (status == 429) throw const SignInException(SignInFailure.rateLimited);
      if (status != null && status >= 400 && status < 500) {
        throw const SignInException(SignInFailure.invalidCredentials);
      }
      // No HTTP answer (or a 5xx): the request never really got through.
      throw const SignInException(SignInFailure.network);
    } catch (error) {
      debugPrint('signInWithPassword failed: $error');
      throw const SignInException(SignInFailure.network);
    }

    final user = res.user;
    if (user == null) throw const SignInException(SignInFailure.invalidCredentials);

    try {
      return await _loadSession(user.id);
    } catch (_) {
      // Auth accepted the password, but the account can't be used (disabled,
      // no profile) or its profile couldn't be read. Never leave a
      // half-signed-in client behind: the next launch would resume it and
      // land the person on a shell where every list is mysteriously empty.
      await _signOutQuietly();
      rethrow;
    }
  }

  Future<AppSession> _loadSession(String userId) async {
    final row = await _client
        .from('profiles')
        .select('full_name, role, disabled')
        .eq('id', userId)
        .maybeSingle();
    if (row == null) throw AccountNotProvisionedException();
    if (row['disabled'] == true) throw AccountDisabledException();
    try {
      return AppSession(
        userId: userId,
        fullName: (row['full_name'] as String?) ?? '',
        role: AppRole.fromDb(row['role'] as String),
      );
    } on ArgumentError {
      throw AccountNotProvisionedException();
    }
  }

  Future<void> _signOutQuietly() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Best effort: the caller is about to treat the session as gone.
    }
  }

  /// Logout must leave nothing behind. This clears the Supabase client's
  /// own session; the app layer additionally throws away every in-memory
  /// list/controller by rebuilding the widget tree under a fresh key on the
  /// next login (see main.dart / app_shell.dart).
  Future<void> signOut() => _client.auth.signOut();
}
