import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/core/utils/subscription_calculator.dart';
import 'package:junior_gym/models/enums.dart';
import 'package:junior_gym/models/member.dart';
import 'package:junior_gym/models/subscription.dart';

/// These are property tests: they compare the app's date math with an
/// independent UTC calendar computation for EVERY day of several years, so
/// they pass in any time zone - and fail (in a zone that observes daylight
/// saving, such as Africa/Cairo) if the code goes back to subtracting local
/// midnights or `Duration(days: 1)`.
///
/// Run them in a DST zone to exercise the bug this guards against:
///   TZ=Africa/Cairo flutter test test/dst_safety_test.dart      (macOS / Linux)
void main() {
  Member memberEndingOn(DateTime end) => Member(
        id: 'm',
        fullName: 'Test',
        whatsAppNumber: '+201000000000',
        gender: Gender.female,
        createdAt: DateTime(2020, 1, 1),
        subscriptionHistory: [
          Subscription(
            id: 's',
            startDate: DateTime(2020, 1, 1),
            duration: SubscriptionDuration.oneMonth,
            endDate: end,
          ),
        ],
      );

  test('daysUntilEnd equals the exact calendar-day difference on every day', () {
    final calculator = SubscriptionCalculator();
    var checked = 0;
    for (var day = DateTime(2025, 1, 1);
        day.isBefore(DateTime(2028, 1, 1));
        day = DateTime(day.year, day.month, day.day + 1)) {
      for (final offset in [-40, -1, 0, 1, 7, 45]) {
        final end = DateTime(day.year, day.month, day.day + offset);
        final sub = memberEndingOn(end).currentSubscription!;
        final expected = DateTime.utc(end.year, end.month, end.day)
            .difference(DateTime.utc(day.year, day.month, day.day))
            .inDays;
        expect(calculator.daysUntilEnd(sub, now: day), expected,
            reason: 'today=$day end=$end');
        checked++;
      }
    }
    expect(checked, greaterThan(6000));
  });

  test('Subscription.create ends the day before start + N months', () {
    for (var day = DateTime(2025, 1, 1);
        day.isBefore(DateTime(2028, 1, 1));
        day = DateTime(day.year, day.month, day.day + 1)) {
      for (final duration in SubscriptionDuration.values) {
        final sub = Subscription.create(id: 'x', startDate: day, duration: duration);

        // Independent computation in UTC (no daylight saving).
        final total = day.month - 1 + duration.months;
        final year = day.year + total ~/ 12;
        final month = total % 12 + 1;
        final lastDayOfTarget = DateTime.utc(year, month + 1, 0).day;
        final dayOfMonth = day.day > lastDayOfTarget ? lastDayOfTarget : day.day;
        final expected = DateTime.utc(year, month, dayOfMonth).subtract(const Duration(days: 1));

        // `DateTime(y, m, d)` is the local start of that calendar day. On the
        // day a DST change skips midnight (Cairo: 2025-04-25 00:00 becomes
        // 01:00) it resolves to 01:00, so comparing against it - instead of
        // asserting hour == 0 - tests the DATE without penalizing that case.
        expect(
          sub.endDate,
          DateTime(expected.year, expected.month, expected.day),
          reason: 'start=$day duration=${duration.months}m',
        );
      }
    }
  });
}
