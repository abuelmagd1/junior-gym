import 'package:flutter/material.dart';
import '../../models/enums.dart';
import '../../models/member.dart';
import '../../l10n/app_strings.dart';
import '../utils/initials.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/subscription_calculator.dart';
import 'status_badge.dart';
import 'whatsapp_button.dart';

/// The reusable row for every member list in the app. When [showCountdown]
/// is true (Expiring / Expired screens) the remaining-day number is
/// rendered as the dominant scoreboard element — the signature interaction
/// this whole design hinges on: read urgency before you read the name.
class MemberTile extends StatelessWidget {
  final Member member;
  final SubscriptionCalculator calculator;
  final VoidCallback? onTap;
  final VoidCallback? onWhatsApp;
  final bool showCountdown;

  const MemberTile({
    super.key,
    required this.member,
    required this.calculator,
    this.onTap,
    this.onWhatsApp,
    this.showCountdown = false,
  });

  Color get _genderAccent =>
      member.gender == Gender.male ? AppColors.menAccent : AppColors.womenAccent;

  @override
  Widget build(BuildContext context) {
    final status = calculator.statusFor(member);
    final remainingText = calculator.remainingDaysText(member, AppStrings.of(context));

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            _Avatar(name: member.fullName, accent: _genderAccent),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.fullName,
                    style: AppTypography.bodyStrong(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  StatusBadge(status: status),
                  if (!showCountdown) ...[
                    const SizedBox(height: 4),
                    Text(remainingText, style: AppTypography.caption()),
                  ],
                ],
              ),
            ),
            if (showCountdown) ...[
              const SizedBox(width: AppSpacing.xs),
              _CountdownNumeral(
                numeral: calculator.remainingDaysNumeral(member),
                status: status,
                tier: calculator.urgencyTierFor(member),
              ),
            ],
            const SizedBox(width: AppSpacing.sm),
            if (onWhatsApp != null) WhatsAppButton(onTap: onWhatsApp!),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final Color accent;
  const _Avatar({required this.name, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        initialsOf(name),
        style: AppTypography.bodyStrong(color: accent),
      ),
    );
  }
}

class _CountdownNumeral extends StatelessWidget {
  final String numeral;
  final SubscriptionStatus status;
  final UrgencyTier tier;
  const _CountdownNumeral({required this.numeral, required this.status, required this.tier});

  Color _color() {
    if (status == SubscriptionStatus.expired) return AppColors.statusExpired;
    if (status != SubscriptionStatus.expiringSoon) return AppColors.textSecondary;
    // Within "Expiring Soon", read urgency as a gradient rather than one
    // flat amber — today/tomorrow should visually alarm more than "7 days
    // left" does, even though both carry the same status badge.
    switch (tier) {
      case UrgencyTier.critical:
        return AppColors.statusExpired;
      case UrgencyTier.high:
        return AppColors.statusExpiringSoon;
      case UrgencyTier.medium:
      case UrgencyTier.none:
        return AppColors.statusExpiringSoon.withValues(alpha: 0.75);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          numeral,
          style: AppTypography.statNumber(color: color).copyWith(fontSize: 26),
        ),
        Text(
          status == SubscriptionStatus.expired
              ? AppStrings.of(context).daysAgoCaption
              : AppStrings.of(context).daysLeftCaption,
          style: AppTypography.caption(color: color),
        ),
      ],
    );
  }
}


