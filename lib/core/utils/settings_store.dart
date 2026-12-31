import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the few device-level preferences that are not the language
/// (that one lives in LocaleController). Reading and writing NEVER throws:
/// a broken preferences store must not stop the app from starting.
class SettingsStore {
  SettingsStore._();

  static const String _thresholdKey = 'expiring_soon_threshold_days';
  static const int minThresholdDays = 1;
  static const int maxThresholdDays = 14;
  static const int defaultThresholdDays = 7;

  /// The saved "expiring soon" window, or the default when nothing valid is
  /// saved. Before this existed the slider in Settings changed the value in
  /// memory only, so it silently went back to 7 on every launch.
  static Future<int> loadThresholdDays() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_thresholdKey);
      if (saved == null) return defaultThresholdDays;
      return saved.clamp(minThresholdDays, maxThresholdDays);
    } catch (error) {
      debugPrint('SettingsStore.loadThresholdDays failed, using default: $error');
      return defaultThresholdDays;
    }
  }

  static Future<void> saveThresholdDays(int days) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_thresholdKey, days.clamp(minThresholdDays, maxThresholdDays));
    } catch (error) {
      debugPrint('SettingsStore.saveThresholdDays failed: $error');
    }
  }
}
