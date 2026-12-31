import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:junior_gym/core/utils/date_formatter.dart';
import 'package:junior_gym/core/utils/digits.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
  });

  final arabicIndic = RegExp('[\u0660-\u0669\u06F0-\u06F9]');

  group('toWesternDigits', () {
    test('converts both Arabic digit sets and leaves the rest', () {
      expect(toWesternDigits('\u0662\u0660\u0662\u0666 / \u06F1\u06F2 abc'), '2026 / 12 abc');
    });
  });

  group('AppDateFormatter', () {
    final date = DateTime(2026, 4, 30);

    test('English', () {
      expect(AppDateFormatter.medium(date), '30 Apr 2026');
      expect(AppDateFormatter.short(date), '30/04/2026');
      expect(AppDateFormatter.monthYear(date), 'April 2026');
    });

    test('Arabic month names, but Western digits like the rest of the app', () {
      final medium = AppDateFormatter.medium(date, locale: 'ar');
      final monthYear = AppDateFormatter.monthYear(date, locale: 'ar');
      expect(medium, contains('2026'));
      expect(monthYear, contains('2026'));
      expect(arabicIndic.hasMatch(medium), isFalse);
      expect(arabicIndic.hasMatch(monthYear), isFalse);
      expect(medium, isNot('30 Apr 2026')); // the month really is Arabic
    });

    test('an unknown locale falls back to English instead of crashing', () {
      expect(AppDateFormatter.medium(date, locale: 'zz'), '30 Apr 2026');
    });
  });
}
