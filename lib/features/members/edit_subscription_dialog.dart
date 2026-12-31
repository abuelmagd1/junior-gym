import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_formatter.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/duration_localization.dart';
import '../../models/enums.dart';
import '../../models/subscription.dart';

/// What the Super Junior chose in [EditSubscriptionDialog].
class SubscriptionEdit {
  final DateTime startDate;
  final SubscriptionDuration duration;
  const SubscriptionEdit(this.startDate, this.duration);
}

/// Correct a subscription's start date and/or duration. Pops a
/// [SubscriptionEdit], or null when cancelled or nothing changed.
///
/// The end date shown is only a preview, computed with the same rule as the
/// database (`Subscription.create`); the database recomputes it when saving.
class EditSubscriptionDialog extends StatefulWidget {
  final Subscription subscription;
  const EditSubscriptionDialog({super.key, required this.subscription});

  @override
  State<EditSubscriptionDialog> createState() => _EditSubscriptionDialogState();
}

class _EditSubscriptionDialogState extends State<EditSubscriptionDialog> {
  late DateTime _start = widget.subscription.startDate;
  late SubscriptionDuration _duration = widget.subscription.duration;

  DateTime get _end =>
      Subscription.create(id: 'preview', startDate: _start, duration: _duration).endDate;

  bool get _changed =>
      _start != widget.subscription.startDate || _duration != widget.subscription.duration;

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      // Old records need correcting too, so the range goes well into the past.
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 2, now.month, now.day),
    );
    if (picked != null && mounted) {
      setState(() => _start = DateTime(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      title: Text(strings.editSubscriptionAction),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.subscriptionStartInfoLabel, style: AppTypography.caption()),
            const SizedBox(height: AppSpacing.xs),
            InkWell(
              onTap: _pickStart,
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
                    const Icon(Icons.event_rounded, size: 18, color: AppColors.textMuted),
                    const SizedBox(width: AppSpacing.sm),
                    Text(AppDateFormatter.mediumOf(context, _start),
                        style: AppTypography.bodyStrong()),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(strings.subscriptionDurationLabel, style: AppTypography.caption()),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: SubscriptionDuration.values.map((d) {
                final selected = d == _duration;
                return ChoiceChip(
                  label: Text(d.label(strings)),
                  selected: selected,
                  onSelected: (_) => setState(() => _duration = d),
                  selectedColor: AppColors.brandRed,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(color: selected ? AppColors.brandRed : AppColors.divider),
                  labelStyle: AppTypography.bodyStrong(
                      color: selected ? Colors.white : AppColors.textSecondary),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(strings.subscriptionEndInfoLabel, style: AppTypography.caption()),
            const SizedBox(height: 2),
            Text(
              '${AppDateFormatter.short(_start)} → ${AppDateFormatter.short(_end)}',
              style: AppTypography.bodyStrong(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(strings.cancel)),
        TextButton(
          onPressed: _changed ? () => Navigator.pop(context, SubscriptionEdit(_start, _duration)) : null,
          child: Text(strings.saveChangesButton),
        ),
      ],
    );
  }
}
