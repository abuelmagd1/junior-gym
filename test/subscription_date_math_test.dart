import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/models/enums.dart';
import 'package:junior_gym/models/subscription.dart';

void main() {
  group('Subscription.create date math', () {
    // Every case here mirrors create_subscription() in
    // supabase/schema.sql EXACTLY — these two must never diverge (see
    // AUDIT3.md finding #1). If you change the SQL, add the matching case
    // here and confirm it still passes.

    test('1 month from a normal day: same day next month, minus a day', () {
      final sub = Subscription.create(
        id: 't1',
        startDate: DateTime(2026, 3, 10),
        duration: SubscriptionDuration.oneMonth,
      );
      expect(sub.endDate, DateTime(2026, 4, 9));
    });

    test('1 month from Jan 1 ends Jan 31, not Feb 1', () {
      final sub = Subscription.create(
        id: 't2',
        startDate: DateTime(2026, 1, 1),
        duration: SubscriptionDuration.oneMonth,
      );
      expect(sub.endDate, DateTime(2026, 1, 31));
    });

    test('1 month from Jan 31 clamps into February correctly (non-leap year)', () {
      // 2026 is not a leap year.
      final sub = Subscription.create(
        id: 't3',
        startDate: DateTime(2026, 1, 31),
        duration: SubscriptionDuration.oneMonth,
      );
      // Jan 31 + 1 month clamps to Feb 28 (last day of Feb), then -1 day.
      expect(sub.endDate, DateTime(2026, 2, 27));
    });

    test('1 month from Jan 31 in a leap year lands one day later', () {
      // 2028 is a leap year (Feb has 29 days).
      final sub = Subscription.create(
        id: 't4',
        startDate: DateTime(2028, 1, 31),
        duration: SubscriptionDuration.oneMonth,
      );
      expect(sub.endDate, DateTime(2028, 2, 28));
    });

    test('3 months spans a year boundary correctly', () {
      final sub = Subscription.create(
        id: 't5',
        startDate: DateTime(2026, 11, 15),
        duration: SubscriptionDuration.threeMonths,
      );
      expect(sub.endDate, DateTime(2027, 2, 14));
    });

    test('6 months from a 31-day month clamps into a 30-day month', () {
      final sub = Subscription.create(
        id: 't6',
        startDate: DateTime(2026, 8, 31),
        duration: SubscriptionDuration.sixMonths,
      );
      // Aug 31 + 6 months = Feb 28 2027 (clamped, non-leap), then -1 day.
      expect(sub.endDate, DateTime(2027, 2, 27));
    });

    test('1 year preserves the exact day (2027 is not a leap year)', () {
      final sub = Subscription.create(
        id: 't7',
        startDate: DateTime(2026, 6, 15),
        duration: SubscriptionDuration.oneYear,
      );
      expect(sub.endDate, DateTime(2027, 6, 14));
    });

    test('1 year starting on Feb 29 of a leap year clamps sensibly', () {
      final sub = Subscription.create(
        id: 't8',
        startDate: DateTime(2028, 2, 29), // 2028 is a leap year
        duration: SubscriptionDuration.oneYear,
      );
      // Feb 29 2028 + 12 months = Feb 29 2029, but 2029 is not a leap
      // year, so it clamps to Feb 28 2029, then -1 day.
      expect(sub.endDate, DateTime(2029, 2, 27));
    });
  });
}
