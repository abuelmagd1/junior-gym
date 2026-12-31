import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/core/storage/secure_session_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeStore implements SecureKeyValueStore {
  final Map<String, String> data = {};
  bool failReads = false;
  bool failWrites = false;
  bool failContains = false;
  final List<String> deleted = [];

  @override
  Future<bool> containsKey(String key) async {
    if (failContains) throw Exception('keystore unavailable');
    return data.containsKey(key);
  }

  @override
  Future<void> delete(String key) async {
    deleted.add(key);
    data.remove(key);
  }

  @override
  Future<String?> read(String key) async {
    if (failReads) throw Exception('decryption failed');
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw Exception('keystore unavailable');
    data[key] = value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const legacyKey = 'sb-abcdefgh-auth-token';
  const session = '{"access_token":"a","refresh_token":"r"}';

  late _FakeStore store;
  SecureSessionStorage build({String? legacy}) =>
      SecureSessionStorage(store: store, legacyPreferencesKey: legacy);

  setUp(() {
    store = _FakeStore();
    SharedPreferences.setMockInitialValues({});
  });

  test('persist, read and remove a session', () async {
    final storage = build();
    expect(await storage.hasAccessToken(), isFalse);

    await storage.persistSession(session);
    expect(await storage.hasAccessToken(), isTrue);
    expect(await storage.accessToken(), session);

    await storage.removePersistedSession();
    expect(await storage.hasAccessToken(), isFalse);
    expect(await storage.accessToken(), isNull);
  });

  test('an unreadable entry is treated as signed out and cleared, never thrown', () async {
    final storage = build();
    await storage.persistSession(session);

    store.failReads = true;
    expect(await storage.accessToken(), isNull);
    expect(store.deleted, isNotEmpty);
  });

  test('an unavailable store reports "no session" instead of throwing', () async {
    final storage = build();
    store.failContains = true;
    expect(await storage.hasAccessToken(), isFalse);
  });

  test('a failed write does not throw (the session just is not persisted)', () async {
    final storage = build();
    store.failWrites = true;
    await storage.persistSession(session); // must complete normally
    store.failWrites = false;
    expect(await storage.hasAccessToken(), isFalse);
  });

  group('migration from the old SharedPreferences entry', () {
    test('moves the session and deletes the readable copy', () async {
      SharedPreferences.setMockInitialValues({legacyKey: session});
      final storage = build(legacy: legacyKey);

      await storage.initialize();

      expect(await storage.accessToken(), session);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(legacyKey), isFalse);
    });

    test('never overwrites a session already in the secure store, but still removes the readable copy', () async {
      SharedPreferences.setMockInitialValues({legacyKey: '{"old":true}'});
      store.data['junior_gym.supabase.session'] = session;
      final storage = build(legacy: legacyKey);

      await storage.initialize();

      expect(await storage.accessToken(), session);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(legacyKey), isFalse);
    });

    test('keeps the old copy if the secure write fails, so it can be retried', () async {
      SharedPreferences.setMockInitialValues({legacyKey: session});
      store.failWrites = true;
      final storage = build(legacy: legacyKey);

      await storage.initialize(); // must not throw

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(legacyKey), session);
    });

    test('nothing to migrate: nothing happens', () async {
      final storage = build(legacy: legacyKey);
      await storage.initialize();
      expect(await storage.hasAccessToken(), isFalse);
    });

    test('migration is off without a legacy key', () async {
      SharedPreferences.setMockInitialValues({legacyKey: session});
      final storage = build();
      await storage.initialize();

      expect(await storage.hasAccessToken(), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(legacyKey), isTrue);
    });
  });
}
