import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'digits.dart';

/// Centralized date display so formatting never drifts between screens.
///
/// Month names follow the app language (the `...Of(context)` variants read
/// it), but digits are always Western: the Arabic locale would print
/// ٢٠٢٦ here while every other number in the app is 2026.
class AppDateFormatter {
  AppDateFormatter._();

  static String _format(String pattern, DateTime date, String locale) {
    try {
      return toWesternDigits(DateFormat(pattern, locale).format(date));
    } catch (_) {
      // Locale data not available (should not happen once the app's
      // localization delegates have loaded): fall back to English names
      // rather than crash a screen over a date label.
      return toWesternDigits(DateFormat(pattern, 'en').format(date));
    }
  }

  static String medium(DateTime date, {String locale = 'en'}) =>
      _format('d MMM yyyy', date, locale);

  static String short(DateTime date, {String locale = 'en'}) =>
      _format('dd/MM/yyyy', date, locale);

  static String monthYear(DateTime date, {String locale = 'en'}) =>
      _format('MMMM yyyy', date, locale);

  /// Same as [medium] in the language the app is currently showing.
  static String mediumOf(BuildContext context, DateTime date) =>
      medium(date, locale: Localizations.localeOf(context).languageCode);

  /// Same as [monthYear] in the language the app is currently showing.
  static String monthYearOf(BuildContext context, DateTime date) =>
      monthYear(date, locale: Localizations.localeOf(context).languageCode);
}
