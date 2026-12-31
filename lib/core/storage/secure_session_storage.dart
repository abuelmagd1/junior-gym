import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The four operations the session store needs. A tiny seam so the logic
/// below can be tested without the native plugin.
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<bool> containsKey(String key);
}

/// [SecureKeyValueStore] on top of flutter_secure_storage (Android Keystore /
/// iOS Keychain).
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<bool> containsKey(String key) => _storage.containsKey(key: key);
}

/// Keeps the Supabase login session (access + refresh token) in the platform's
/// encrypted store instead of plain SharedPreferences.
///
/// A refresh token is effectively a long-lived key to this account, and the
/// default storage writes it as readable text in the app's preferences file
/// (visible on a rooted phone or through a device backup). Here it is
/// encrypted with a key held by the Android Keystore.
///
/// Failure policy: this class never throws. If the secure store is unreadable
/// (for example after the Keystore key was lost on a restored device) the
/// session is treated as absent: the person signs in again, and the app keeps
/// working.
///
/// Migration: on first start after the upgrade, a session left in the old
/// SharedPreferences entry is moved into the secure store and the plain copy
/// is deleted, so nobody is signed out and no readable token stays behind.
class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage({
    required SecureKeyValueStore store,
    this.legacyPreferencesKey,
    String key = 'junior_gym.supabase.session',
  })  : _store = store,
        _key = key;

  final SecureKeyValueStore _store;
  final String _key;

  /// The SharedPreferences key supabase_flutter used before (see
  /// `AppConfig.legacySessionKey`). Null disables the migration.
  final String? legacyPreferencesKey;

  @override
  Future<void> initialize() async {
    final legacyKey = legacyPreferencesKey;
    if (legacyKey == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacySession = prefs.getString(legacyKey);
      if (legacySession == null) return;

      // Never overwrite a session that is already in the secure store.
      if (!await _store.containsKey(_key)) {
        await _store.write(_key, legacySession);
      }
      // Reached only if the secure write did not throw: the readable copy
      // goes away. If it threw, the old copy stays and the move is retried
      // on the next launch.
      await prefs.remove(legacyKey);
    } catch (error) {
      debugPrint('SecureSessionStorage: migration skipped: $error');
    }
  }

  @override
  Future<bool> hasAccessToken() async {
    try {
      return await _store.containsKey(_key);
    } catch (error) {
      debugPrint('SecureSessionStorage: containsKey failed: $error');
      return false;
    }
  }

  @override
  Future<String?> accessToken() async {
    try {
      return await _store.read(_key);
    } catch (error) {
      debugPrint('SecureSessionStorage: read failed, treating as signed out: $error');
      // An entry that cannot be decrypted will never become readable; drop
      // it so the next sign-in starts clean.
      await _deleteQuietly();
      return null;
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    try {
      await _store.write(_key, persistSessionString);
    } catch (error) {
      // The session still works for this run; it just will not survive a
      // restart.
      debugPrint('SecureSessionStorage: write failed: $error');
    }
  }

  @override
  Future<void> removePersistedSession() => _deleteQuietly();

  Future<void> _deleteQuietly() async {
    try {
      await _store.delete(_key);
    } catch (error) {
      debugPrint('SecureSessionStorage: delete failed: $error');
    }
  }
}
