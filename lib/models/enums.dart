enum Gender { male, female }

enum SubscriptionDuration {
  oneMonth,
  threeMonths,
  sixMonths,
  oneYear;

  int get months {
    switch (this) {
      case SubscriptionDuration.oneMonth:
        return 1;
      case SubscriptionDuration.threeMonths:
        return 3;
      case SubscriptionDuration.sixMonths:
        return 6;
      case SubscriptionDuration.oneYear:
        return 12;
    }
  }

  /// English-only, never shown in the UI (which always goes through
  /// `SubscriptionDurationLocalization.label(strings)` — see
  /// lib/l10n/duration_localization.dart). Kept only for logs/debugging
  /// where a stable, locale-independent identifier is useful.
  String labelEn() {
    switch (this) {
      case SubscriptionDuration.oneMonth:
        return '1 Month';
      case SubscriptionDuration.threeMonths:
        return '3 Months';
      case SubscriptionDuration.sixMonths:
        return '6 Months';
      case SubscriptionDuration.oneYear:
        return '1 Year';
    }
  }
}

/// Always DERIVED from dates — never stored or set manually.
/// See SubscriptionCalculator, the single source of truth.
enum SubscriptionStatus { active, expiringSoon, expired, none }
