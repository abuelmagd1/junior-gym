import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'app_strings.dart';
import 'app_strings_ar.dart';
import 'app_strings_en.dart';

class AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppStringsDelegate();

  static const supportedLocales = [Locale('en'), Locale('ar')];

  @override
  bool isSupported(Locale locale) =>
      supportedLocales.any((l) => l.languageCode == locale.languageCode);

  /// The strings are plain in-memory objects, so load them SYNCHRONOUSLY.
  /// A normal async Future finishes a microtask later, and until it does the
  /// Localizations widget builds nothing - a blank frame at launch.
  @override
  Future<AppStrings> load(Locale locale) {
    final AppStrings strings =
        locale.languageCode == 'ar' ? AppStringsAr() : AppStringsEn();
    return SynchronousFuture<AppStrings>(strings);
  }

  @override
  bool shouldReload(AppStringsDelegate old) => false;
}
