import 'dart:convert';

/// Build-time configuration. Override per environment with
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`;
/// the defaults below keep a plain `flutter run` working.
///
/// The anon (public) key is safe to ship in the app ONLY because every table
/// it can reach is protected by Row-Level Security. What must NEVER ship is
/// a service_role / secret key - [validate] refuses to start with one.
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL',
      defaultValue: 'https://cvljfvftizezlafqehau.supabase.co');

  static const String supabaseAnonKey = String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN2bGpmdmZ0aXplemxhZnFlaGF1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODgwOTQ0MzYsImV4cCI6MjEwMzY3MDQzNn0.nHAM2SnIH3EkdFaJmJ9DZFbRJ0otRDBxI0NjRZvQGl4');

  /// The SharedPreferences key supabase_flutter's DEFAULT storage uses for the
  /// session (same formula as the package). Needed once, to move an existing
  /// login into the secure store and delete the plain-text copy.
  static String get legacySessionKey =>
      'sb-${Uri.parse(supabaseUrl).host.split('.').first}-auth-token';

  /// Throws a [StateError] with a readable message when the configuration
  /// is unusable or dangerous. Called once, before Supabase starts.
  static void validate() {
    final uri = Uri.tryParse(supabaseUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw StateError('SUPABASE_URL is missing or is not an https URL.');
    }
    final key = supabaseAnonKey.trim();
    if (key.isEmpty) {
      throw StateError('SUPABASE_ANON_KEY is missing.');
    }
    if (key.startsWith('sb_secret_') || _jwtRole(key) == 'service_role') {
      throw StateError(
          'A privileged (service_role / secret) key was supplied. Only the '
          'public anon key may be used inside the app.');
    }
  }

  /// The `role` claim of a legacy JWT-style key, or null if it isn't one.
  static String? _jwtRole(String key) {
    final parts = key.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = utf8.decode(base64Url.decode(base64.normalize(parts[1])));
      final decoded = jsonDecode(payload);
      return decoded is Map ? decoded['role'] as String? : null;
    } catch (_) {
      return null;
    }
  }
}
