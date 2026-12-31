import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Expanded: a long (Arabic) title wraps instead of overflowing the row.
        Expanded(child: Text(title, style: AppTypography.headline())),
        if (actionLabel != null)
          // Was a bare GestureDetector around the text: a hit area as small as
          // the word itself, no ripple, and not announced as a button by screen
          // readers. Now a proper 48dp-high tap target.
          Semantics(
            button: true,
            child: InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: Center(
                    child: Text(
                      actionLabel!,
                      style: AppTypography.bodyStrong(color: AppColors.brandRedText),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
