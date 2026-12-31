import '../models/enums.dart';
import 'app_strings.dart';

extension SubscriptionDurationLocalization on SubscriptionDuration {
  String label(AppStrings strings) {
    switch (this) {
      case SubscriptionDuration.oneMonth:
        return strings.durationOneMonth;
      case SubscriptionDuration.threeMonths:
        return strings.durationThreeMonths;
      case SubscriptionDuration.sixMonths:
        return strings.durationSixMonths;
      case SubscriptionDuration.oneYear:
        return strings.durationOneYear;
    }
  }
}
