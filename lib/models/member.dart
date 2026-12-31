import 'enums.dart';
import 'subscription.dart';

class Member {
  final String id;
  final String fullName;
  final String whatsAppNumber;
  final Gender gender;
  final DateTime createdAt;

  /// Ordered oldest → newest. Last item is the current subscription.
  final List<Subscription> subscriptionHistory;

  const Member({
    required this.id,
    required this.fullName,
    required this.whatsAppNumber,
    required this.gender,
    required this.createdAt,
    required this.subscriptionHistory,
  });

  Subscription? get currentSubscription =>
      subscriptionHistory.isEmpty ? null : subscriptionHistory.last;

  List<Subscription> get pastSubscriptions => subscriptionHistory.length <= 1
      ? const []
      : subscriptionHistory.sublist(0, subscriptionHistory.length - 1).reversed.toList();

  Member copyWith({
    String? fullName,
    String? whatsAppNumber,
    List<Subscription>? subscriptionHistory,
  }) {
    return Member(
      id: id,
      fullName: fullName ?? this.fullName,
      whatsAppNumber: whatsAppNumber ?? this.whatsAppNumber,
      gender: gender,
      createdAt: createdAt,
      subscriptionHistory: subscriptionHistory ?? this.subscriptionHistory,
    );
  }
}
