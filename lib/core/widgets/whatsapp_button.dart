import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum WhatsAppButtonSize { icon, full }

class WhatsAppButton extends StatelessWidget {
  final VoidCallback onTap;
  final WhatsAppButtonSize size;

  const WhatsAppButton({
    super.key,
    required this.onTap,
    this.size = WhatsAppButtonSize.icon,
  });

  static const Color _whatsAppGreen = Color(0xFF25D366);

  @override
  Widget build(BuildContext context) {
    if (size == WhatsAppButtonSize.icon) {
      final label = AppStrings.of(context).contactOnWhatsApp;
      // The visible chip stays compact, but the TAP target is 48x48 (it was
      // 38x38, below the usual minimum) and the icon-only button now has a
      // name for screen readers.
      return Tooltip(
        message: label,
        child: Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: _whatsAppGreen.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(Icons.chat_rounded, size: 20, color: _whatsAppGreen),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.chat_rounded, size: 19),
        label: Text(AppStrings.of(context).contactOnWhatsApp),
        style: ElevatedButton.styleFrom(
          backgroundColor: _whatsAppGreen,
          // White on this green is only 2:1; the dark app background is 9.7:1.
          foregroundColor: AppColors.background,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 4),
          textStyle: AppTypography.button(),
        ),
      ),
    );
  }
}


