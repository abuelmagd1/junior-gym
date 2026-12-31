import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/core/utils/subscription_calculator.dart';
import 'package:junior_gym/l10n/app_strings_en.dart';
import 'package:junior_gym/models/enums.dart';
import 'package:junior_gym/models/member.dart';
import 'package:junior_gym/models/subscription.dart';

Member _memberWithSubscription({
  required DateTime startDate,
  required DateTime endDate,
  Gender gender = Gender.female,
}) {
  return Member(
    id: 'm1',
    fullName: 'Test Member',
    whatsAppNumber: '+201000000000',
    gender: gender,
    createdAt: DateTime(2026, 1, 1),
    subscriptionHistory: [
      Subscription(
        id: 's1',
        startDate: startDate,
        duration: SubscriptionDuration.oneMonth,
        endDate: endDate,
      ),
    ],
  );
}

void main() {
  final now = DateTime(2026, 6, 15);

  group('statusFor', () {
    test('a member with no subscription history is "none"', () {
      final member = Member(
        id: 'm2',
        fullName: 'No Sub',
        whatsAppNumber: '+201000000001',
        gender: Gender.female,
        createdAt: now,
        subscriptionHistory: const [],
      );
      final calculator = SubscriptionCalculator();
      expect(calculator.statusFor(member, now: now), SubscriptionStatus.none);
    });

    test('a future end date beyond the threshold is active', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 6, 1),
        endDate: DateTime(2026, 7, 1), // 16 days out
      );
      final calculator = SubscriptionCalculator(expiringSoonThresholdDays: 7);
      expect(calculator.statusFor(member, now: now), SubscriptionStatus.active);
    });

    test('exactly at the threshold boundary counts as expiring soon', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 5, 15),
        endDate: DateTime(2026, 6, 22), // exactly 7 days out
      );
      final calculator = SubscriptionCalculator(expiringSoonThresholdDays: 7);
      expect(calculator.statusFor(member, now: now), SubscriptionStatus.expiringSoon);
    });

    test('one day past the threshold is still active, not expiring', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 5, 15),
        endDate: DateTime(2026, 6, 23), // 8 days out
      );
      final calculator = SubscriptionCalculator(expiringSoonThresholdDays: 7);
      expect(calculator.statusFor(member, now: now), SubscriptionStatus.active);
    });

    test('ending exactly today is expiring soon, never active', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 5, 15),
        endDate: DateTime(2026, 6, 15),
      );
      final calculator = SubscriptionCalculator(expiringSoonThresholdDays: 7);
      expect(calculator.statusFor(member, now: now), SubscriptionStatus.expiringSoon);
    });

    test('a past end date is always expired, never active', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 4, 1),
        endDate: DateTime(2026, 6, 14), // yesterday
      );
      final calculator = SubscriptionCalculator(expiringSoonThresholdDays: 7);
      expect(calculator.statusFor(member, now: now), SubscriptionStatus.expired);
    });

    test('changing the threshold changes the classification of the same member', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 6, 1),
        endDate: DateTime(2026, 6, 20), // 5 days out
      );
      expect(
        SubscriptionCalculator(expiringSoonThresholdDays: 3).statusFor(member, now: now),
        SubscriptionStatus.active,
      );
      expect(
        SubscriptionCalculator(expiringSoonThresholdDays: 7).statusFor(member, now: now),
        SubscriptionStatus.expiringSoon,
      );
    });
  });

  group('remainingDaysText — the only phrasing used app-wide', () {
    final strings = AppStringsEn();

    final calculator = SubscriptionCalculator(expiringSoonThresholdDays: 7);

    test('today reads as "Expires today", not "0 days remaining"', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 5, 15),
        endDate: DateTime(2026, 6, 15),
      );
      expect(calculator.remainingDaysText(member, strings, now: now), 'Expires today');
    });

    test('singular day is grammatically correct', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 6, 1),
        endDate: DateTime(2026, 6, 16),
      );
      expect(calculator.remainingDaysText(member, strings, now: now), '1 day remaining');
    });

    test('plural days is grammatically correct', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 6, 1),
        endDate: DateTime(2026, 6, 20),
      );
      expect(calculator.remainingDaysText(member, strings, now: now), '5 days remaining');
    });

    test('expired one day ago is singular', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 5, 1),
        endDate: DateTime(2026, 6, 14),
      );
      expect(calculator.remainingDaysText(member, strings, now: now), 'Expired 1 day ago');
    });

    test('expired several days ago is plural', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 5, 1),
        endDate: DateTime(2026, 6, 10),
      );
      expect(calculator.remainingDaysText(member, strings, now: now), 'Expired 5 days ago');
    });
  });

  group('urgencyTierFor — derived, never contradicts statusFor', () {
    final calculator = SubscriptionCalculator(expiringSoonThresholdDays: 7);

    test('expiring today or tomorrow is critical', () {
      final today = _memberWithSubscription(
        startDate: DateTime(2026, 5, 15),
        endDate: DateTime(2026, 6, 15),
      );
      expect(calculator.urgencyTierFor(today, now: now), UrgencyTier.critical);
    });

    test('near the far edge of the warning window is medium, not critical', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 5, 15),
        endDate: DateTime(2026, 6, 22), // 7 days out
      );
      expect(calculator.urgencyTierFor(member, now: now), UrgencyTier.medium);
    });

    test('an active member (outside the window) has no urgency tier', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 6, 1),
        endDate: DateTime(2026, 8, 1),
      );
      expect(calculator.urgencyTierFor(member, now: now), UrgencyTier.none);
    });

    test('an already-expired member has no urgency tier (reads as solid red elsewhere)', () {
      final member = _memberWithSubscription(
        startDate: DateTime(2026, 4, 1),
        endDate: DateTime(2026, 5, 1),
      );
      expect(calculator.urgencyTierFor(member, now: now), UrgencyTier.none);
    });
  });
}


