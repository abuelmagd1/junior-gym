import 'enums.dart';

/// A single subscription period. A member's `history` is a list of these;
/// the most recent one (by startDate) is the "current" subscription.
class Subscription {
  final String id;
  final DateTime startDate;
  final SubscriptionDuration duration;
  final DateTime endDate; // always startDate + duration, computed at creation

  const Subscription({
    required this.id,
    required this.startDate,
    required this.duration,
    required this.endDate,
  });

  /// IMPORTANT: this must produce the exact same end date as the
  /// `create_subscription()` Postgres function - this is used ONLY to show
  /// the admin a preview (Add Member, Renew) before the real write happens
  /// server-side, so if the two diverge the person sees one date on screen
  /// and a different one gets saved. If you ever change the duration math
  /// on either side, change it on both.
  ///
  /// The rule (matching the SQL): start date + N calendar months, then
  /// minus one day - so "1 Month" from Jan 1 ends Jan 31, not Feb 1.
  ///
  /// The "minus one day" is CALENDAR arithmetic (`day - 1`, which the
  /// DateTime constructor normalizes across month/year boundaries), never
  /// `subtract(Duration(days: 1))`. A Duration is 24 elapsed HOURS, and on
  /// a local DateTime a day that contains a daylight-saving change is 23 or
  /// 25 hours long - in a DST time zone (Egypt observes DST) the old code
  /// landed on 23:00 of the wrong calendar date for some start dates, so
  /// the preview disagreed with what the server saved.
  factory Subscription.create({
    required String id,
    required DateTime startDate,
    required SubscriptionDuration duration,
  }) {
    final monthsLater = _addMonths(startDate, duration.months);
    final end = DateTime(monthsLater.year, monthsLater.month, monthsLater.day - 1);
    return Subscription(id: id, startDate: startDate, duration: duration, endDate: end);
  }

  static DateTime _addMonths(DateTime date, int months) {
    final totalMonths = date.month - 1 + months;
    final year = date.year + totalMonths ~/ 12;
    final month = totalMonths % 12 + 1;
    final daysInTargetMonth = DateTime(year, month + 1, 0).day;
    final day = date.day > daysInTargetMonth ? daysInTargetMonth : date.day;
    return DateTime(year, month, day);
  }
}
