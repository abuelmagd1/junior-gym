import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Owns the app's current language and persists it, so switching to Arabic
/// in Settings sticks across restarts. A `ChangeNotifier` - same pattern as
/// DataRefreshBus and SubscriptionCalculator - so `MaterialApp` can listen
/// and rebuild under the new locale immediately.
class LocaleController extends ChangeNotifier {
  static const _prefsKey = 'junior_gym_locale';
  static const _supported = {'ar', 'en'};

  Locale _locale = const Locale('ar');
  Locale get locale => _locale;

  /// Call once at startup, before the first frame, so the persisted choice
  /// is honored from the very first screen. NEVER throws: unreadable
  /// preferences (a corrupted store on some Android devices) fall back to
  /// the default language instead of crashing the app before it paints.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null &&
          _supported.contains(saved) &&
          saved != _locale.languageCode) {
        _locale = Locale(saved);
        notifyListeners();
      }
    } catch (error) {
      debugPrint('LocaleController.load failed, using default: $error');
    }
  }

  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode;
    if (!_supported.contains(code) || code == _locale.languageCode) return;
    _locale = Locale(code);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, code);
    } catch (error) {
      // The language already changed for this session; only persistence failed.
      debugPrint('LocaleController.setLocale could not persist: $error');
    }
  }
}
