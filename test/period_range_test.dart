import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/features/statistics/period_range.dart';

/// Property tests over three years of "today" values. They hold in every time
/// zone, and in one with daylight saving (e.g. `TZ=Africa/Cairo flutter test`)
/// they fail if the boundaries go back to `add(Duration(days: n))`.
void main() {
  bool isStartOfCalendarDay(DateTime d) => d == DateTime(d.year, d.month, d.day);

  int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

  test('every boundary is exactly the start of a calendar day', () {
    for (var day = DateTime(2025, 1, 1);
        day.isBefore(DateTime(2028, 1, 1));
        day = DateTime(day.year, day.month, day.day + 1)) {
      // A realistic "now": afternoon, with minutes.
      final now = DateTime(day.year, day.month, day.day, 15, 42);
      for (final type in [PeriodType.today, PeriodType.last7Days, PeriodType.thisMonth]) {
        final range = PeriodRange.of(type, now: now);
        expect(isStartOfCalendarDay(range.start), isTrue, reason: '$type start on $day');
        expect(isStartOfCalendarDay(range.end), isTrue, reason: '$type end on $day');
        expect(isStartOfCalendarDay(range.previous.start), isTrue,
            reason: '$type previous start on $day');
      }
    }
  });

  test('lengths are exact calendar-day counts', () {
    for (var day = DateTime(2025, 1, 1);
        day.isBefore(DateTime(2028, 1, 1));
        day = DateTime(day.year, day.month, day.day + 1)) {
      final now = DateTime(day.year, day.month, day.day, 9);
      expect(PeriodRange.of(PeriodType.today, now: now).days, 1, reason: '$day');
      expect(PeriodRange.of(PeriodType.last7Days, now: now).days, 7, reason: '$day');
      expect(PeriodRange.of(PeriodType.thisMonth, now: now).days,
          daysInMonth(day.year, day.month),
          reason: '$day');
    }
  });

  test('the previous period is the same length and ends where this one starts', () {
    for (var day = DateTime(2025, 1, 1);
        day.isBefore(DateTime(2028, 1, 1));
        day = DateTime(day.year, day.month, day.day + 1)) {
      final now = DateTime(day.year, day.month, day.day, 23, 59);
      for (final type in PeriodType.values) {
        final range = PeriodRange.of(type, now: now);
        final previous = range.previous;
        expect(previous.end, range.start, reason: '$type $day');
        expect(previous.days, range.days, reason: '$type $day');
      }
    }
  });

  test('today includes the whole day and excludes the next one', () {
    final range = PeriodRange.of(PeriodType.today, now: DateTime(2026, 10, 29, 12));
    expect(range.contains(DateTime(2026, 10, 29)), isTrue);
    expect(range.contains(DateTime(2026, 10, 29, 23, 59, 59)), isTrue);
    expect(range.contains(DateTime(2026, 10, 30)), isFalse);
    expect(range.contains(DateTime(2026, 10, 28, 23, 59, 59)), isFalse);
  });

  test('last 7 days ends with today', () {
    final range = PeriodRange.of(PeriodType.last7Days, now: DateTime(2026, 4, 30, 8));
    expect(range.lastDay, DateTime(2026, 4, 30));
    expect(range.start, DateTime(2026, 4, 24));
  });

  group('custom', () {
    final now = DateTime(2026, 10, 1, 10);

    test('the end day is inclusive', () {
      final range = PeriodRange.of(PeriodType.custom,
          now: now, customStart: DateTime(2026, 9, 10), customEnd: DateTime(2026, 9, 12));
      expect(range.start, DateTime(2026, 9, 10));
      expect(range.lastDay, DateTime(2026, 9, 12));
      expect(range.days, 3);
    });

    test('an end before the start is swapped, never empty or negative', () {
      final range = PeriodRange.of(PeriodType.custom,
          now: now, customStart: DateTime(2026, 9, 20), customEnd: DateTime(2026, 9, 10));
      expect(range.start, DateTime(2026, 9, 10));
      expect(range.lastDay, DateTime(2026, 9, 20));
      expect(range.days, 11);
    });

    test('defaults: from the 1st of this month to today', () {
      final range = PeriodRange.of(PeriodType.custom, now: now);
      expect(range.start, DateTime(2026, 10, 1));
      expect(range.lastDay, DateTime(2026, 10, 1));
    });

    test('a time of day on the picked dates is ignored', () {
      final range = PeriodRange.of(PeriodType.custom,
          now: now,
          customStart: DateTime(2026, 9, 10, 18, 30),
          customEnd: DateTime(2026, 9, 10, 2));
      expect(range.start, DateTime(2026, 9, 10));
      expect(range.days, 1);
    });
  });
}
