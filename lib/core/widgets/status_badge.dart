import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../models/enums.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class StatusBadge extends StatelessWidget {
  final SubscriptionStatus status;
  const StatusBadge({super.key, required this.status});

  ({Color color, Color textColor, Color bg, IconData icon, String label}) _spec(
      AppStrings strings) {
    switch (status) {
      case SubscriptionStatus.active:
        return (
          color: AppColors.statusActive,
          textColor: AppColors.statusActive,
          bg: AppColors.statusActiveDim,
          icon: Icons.check_circle_rounded,
          label: strings.statusActive,
        );
      case SubscriptionStatus.expiringSoon:
        return (
          color: AppColors.statusExpiringSoon,
          textColor: AppColors.statusExpiringSoon,
          bg: AppColors.statusExpiringSoonDim,
          icon: Icons.schedule_rounded,
          label: strings.statusExpiringSoon,
        );
      case SubscriptionStatus.expired:
        return (
          color: AppColors.statusExpired,
          textColor: AppColors.brandRedText, // 3.4:1 on its own tint; this is 5.3:1
          bg: AppColors.statusExpiredDim,
          icon: Icons.cancel_rounded,
          label: strings.statusExpired,
        );
      case SubscriptionStatus.none:
        return (
          color: AppColors.textMuted,
          textColor: AppColors.textMuted,
          bg: AppColors.surfaceOverlay,
          icon: Icons.remove_circle_outline_rounded,
          label: strings.statusNone,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _spec(AppStrings.of(context));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
      decoration: BoxDecoration(
        color: s.bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(s.icon, size: 14, color: s.color),
          const SizedBox(width: 6),
          Text(s.label, style: AppTypography.caption(color: s.textColor)),
        ],
      ),
    );
  }
}


