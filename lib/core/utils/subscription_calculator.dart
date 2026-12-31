import 'package:flutter/foundation.dart';
import '../../l10n/app_strings.dart';
import '../../models/enums.dart';
import '../../models/member.dart';
import '../../models/subscription.dart';

/// The ONLY place in the app allowed to decide subscription status or
/// remaining-days text. Every screen (Home, Men, Women, Search, Details,
/// Expiring, Expired) must call through here so the same member can never
/// show two different numbers in two different places.
///
/// [expiringSoonThresholdDays] is configurable from Settings and injected
/// here rather than hard-coded.
class SubscriptionCalculator extends ChangeNotifier {
  SubscriptionCalculator({int expiringSoonThresholdDays = 7})
      : _expiringSoonThresholdDays = expiringSoonThresholdDays;

  int _expiringSoonThresholdDays;
  int get expiringSoonThresholdDays => _expiringSoonThresholdDays;

  /// Settings calls this - and because every screen holds the SAME instance
  /// (injected once from main.dart), the threshold change is visible
  /// everywhere immediately.
  set expiringSoonThresholdDays(int value) {
    if (value == _expiringSoonThresholdDays) return;
    _expiringSoonThresholdDays = value;
    notifyListeners();
  }

  /// A calendar day as a UTC midnight. UTC has no daylight-saving changes,
  /// so the difference between two of these is an exact number of days.
  /// Subtracting two LOCAL midnights is not: across a spring-forward change
  /// the gap is 23 hours short of a day, `inDays` truncates it, and every
  /// count that spans the change came out one day too low.
  static DateTime _calendarDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  /// Whole calendar days between "today" and the subscription end date.
  /// Positive = days remaining. Negative = days since expiry.
  int daysUntilEnd(Subscription subscription, {DateTime? now}) {
    final today = _calendarDay(now ?? DateTime.now());
    final end = _calendarDay(subscription.endDate);
    return end.difference(today).inDays;
  }

  SubscriptionStatus statusFor(Member member, {DateTime? now}) {
    final current = member.currentSubscription;
    if (current == null) return SubscriptionStatus.none;
    final days = daysUntilEnd(current, now: now);
    if (days < 0) return SubscriptionStatus.expired;
    if (days <= expiringSoonThresholdDays) return SubscriptionStatus.expiringSoon;
    return SubscriptionStatus.active;
  }

  /// Human-readable remaining-days text - the ONLY phrasing used app-wide,
  /// localized through [strings] (it used to be hard-coded English, so the
  /// Arabic UI showed "5 days remaining").
  String remainingDaysText(Member member, AppStrings strings, {DateTime? now}) {
    final current = member.currentSubscription;
    if (current == null) return strings.noSubscriptionText;
    final days = daysUntilEnd(current, now: now);
    if (days == 0) return strings.expiresTodayText;
    if (days > 0) return strings.daysRemainingText(days);
    return strings.expiredDaysAgoText(days.abs());
  }

  /// Short numeral used for the scoreboard-style urgency ledger.
  /// e.g. "3", "0", "5" (magnitude only - sign is carried by color/label).
  String remainingDaysNumeral(Member member, {DateTime? now}) {
    final current = member.currentSubscription;
    if (current == null) return '\u2014';
    final days = daysUntilEnd(current, now: now);
    return days.abs().toString();
  }

  /// A finer-grained color tier WITHIN the "Expiring Soon" status, purely
  /// for the countdown display. Derived from the same [daysUntilEnd] used
  /// everywhere else, so it can never contradict a member's actual status.
  /// Scales with whatever threshold Settings is currently set to.
  UrgencyTier urgencyTierFor(Member member, {DateTime? now}) {
    final current = member.currentSubscription;
    if (current == null) return UrgencyTier.none;
    final days = daysUntilEnd(current, now: now);
    if (days < 0) return UrgencyTier.none; // expired already reads as solid red elsewhere
    if (days > expiringSoonThresholdDays) return UrgencyTier.none; // not in the warning window
    if (days <= 1) return UrgencyTier.critical;
    final highCutoff =
        (expiringSoonThresholdDays / 2).ceil().clamp(2, expiringSoonThresholdDays);
    return days <= highCutoff ? UrgencyTier.high : UrgencyTier.medium;
  }
}

enum UrgencyTier { none, medium, high, critical }
