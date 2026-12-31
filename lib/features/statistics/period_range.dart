/// The periods the Statistics screen can show.
enum PeriodType { today, last7Days, thisMonth, custom }

/// A range of calendar days from [start] (included) up to [end] (excluded).
/// Both ends are always the START of a calendar day.
class PeriodRange {
  final DateTime start;
  final DateTime end; // exclusive

  const PeriodRange(this.start, this.end);

  /// The last day that is actually inside the range (what the UI prints).
  DateTime get lastDay => addDays(end, -1);

  /// Number of calendar days covered.
  int get days => daysBetween(start, end);

  bool contains(DateTime moment) => !moment.isBefore(start) && moment.isBefore(end);

  /// The range of the same length that ends where this one starts - what a
  /// period is compared against ("vs the previous period").
  PeriodRange get previous => PeriodRange(addDays(start, -days), start);

  @override
  bool operator ==(Object other) =>
      other is PeriodRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'PeriodRange($start -> $end)';

  /// Calendar arithmetic, NOT `add(Duration(days: n))`. A Duration is n*24
  /// elapsed hours, and on a local DateTime a day that contains a daylight
  /// saving change is 23 or 25 hours long (Egypt observes DST) - the old
  /// code produced boundaries at 01:00 or 23:00 and put members and
  /// subscriptions into the wrong day.
  static DateTime addDays(DateTime date, int n) =>
      DateTime(date.year, date.month, date.day + n);

  /// Whole calendar days between two dates (UTC math: no DST).
  static int daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day)
          .difference(DateTime.utc(from.year, from.month, from.day))
          .inDays;

  /// [customStart]/[customEnd] are inclusive days; when they are in the wrong
  /// order the range is swapped rather than becoming empty or negative.
  static PeriodRange of(
    PeriodType type, {
    required DateTime now,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    switch (type) {
      case PeriodType.today:
        return PeriodRange(today, addDays(today, 1));
      case PeriodType.last7Days:
        final end = addDays(today, 1);
        return PeriodRange(addDays(end, -7), end);
      case PeriodType.thisMonth:
        return PeriodRange(
          DateTime(now.year, now.month, 1),
          DateTime(now.year, now.month + 1, 1),
        );
      case PeriodType.custom:
        var first = customStart ?? DateTime(now.year, now.month, 1);
        var last = customEnd ?? today;
        if (last.isBefore(first)) {
          final swap = first;
          first = last;
          last = swap;
        }
        return PeriodRange(
          DateTime(first.year, first.month, first.day),
          addDays(DateTime(last.year, last.month, last.day), 1),
        );
    }
  }
}
