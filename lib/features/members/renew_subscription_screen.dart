import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/primary_button.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/duration_localization.dart';
import '../../models/enums.dart';
import '../../models/member.dart';
import '../../models/subscription.dart';
import '../../services/member_service.dart';

class RenewSubscriptionScreen extends StatefulWidget {
  final Member member;
  final MemberService memberService;
  final DataRefreshBus dataBus;

  const RenewSubscriptionScreen({
    super.key,
    required this.member,
    required this.memberService,
    required this.dataBus,
  });

  @override
  State<RenewSubscriptionScreen> createState() => _RenewSubscriptionScreenState();
}

class _RenewSubscriptionScreenState extends State<RenewSubscriptionScreen> {
  late DateTime _startDate;
  SubscriptionDuration _duration = SubscriptionDuration.oneMonth;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Renewal always starts from today, regardless of any time still left
    // on the current subscription — the new period is a clean month (or
    // chosen duration) from the day of renewal, not a continuation of the
    // old one. The old period's dates are shown in the "Current" summary
    // row below purely for reference.
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
  }

  DateTime get _endDatePreview =>
      Subscription.create(id: 'preview', startDate: _startDate, duration: _duration).endDate;

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme:
              Theme.of(context).colorScheme.copyWith(primary: AppColors.brandRed),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _startDate = picked);
  }

  Future<void> _confirm() async {
    if (_saving) return; // guards a fast double-tap (AUDIT.md #4)
    final strings = AppStrings.of(context);
    setState(() => _saving = true);
    try {
      final updated = await widget.memberService.renewSubscription(
        memberId: widget.member.id,
        startDate: _startDate,
        duration: _duration,
        expectedCurrentEndDate: widget.member.currentSubscription?.endDate,
      );
      // Before the `mounted` check: the renewal is saved even if the person
      // left the screen meanwhile, so the lists must still refresh.
      widget.dataBus.bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.renewalSuccess),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(updated);
    } on DuplicateRenewalException catch (e) {
      // Someone (another device, another tab) already renewed this member:
      // the data on screen is out of date, so refresh the lists too.
      widget.dataBus.bump();
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.statusExpiringSoon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error, stack) {
      debugPrint('Renew failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.renewalGenericError),
          backgroundColor: AppColors.statusExpired,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.member.currentSubscription;
    final strings = AppStrings.of(context);

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
      appBar: AppBar(title: Text(strings.renewSubscriptionTitle)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, AppSpacing.xl),
          children: [
            Text(widget.member.fullName, style: AppTypography.headline()),
            const SizedBox(height: AppSpacing.lg),
            Text(strings.renewalStartDateLabel, style: AppTypography.caption()),
            const SizedBox(height: AppSpacing.xs),
            InkWell(
              onTap: _pickStartDate,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.textMuted),
                    const SizedBox(width: AppSpacing.sm),
                    Text(AppDateFormatter.mediumOf(context, _startDate), style: AppTypography.bodyStrong()),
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
            const SizedBox(height: AppSpacing.xl),
            Text(strings.summaryLabel, style: AppTypography.overline()),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(strings.currentLabel, style: AppTypography.body()),
                      Text(
                        current != null
                            ? '${AppDateFormatter.short(current.startDate)} → ${AppDateFormatter.short(current.endDate)}'
                            : strings.noPreviousPeriod,
                        style: AppTypography.bodyStrong(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  const Divider(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(strings.newLabel, style: AppTypography.bodyStrong()),
                      Text(
                        '${AppDateFormatter.short(_startDate)} → ${AppDateFormatter.short(_endDatePreview)}',
                        style: AppTypography.bodyStrong(color: AppColors.brandRedText),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: strings.confirmRenewalButton,
              onPressed: _confirm,
              loading: _saving,
            ),
          ],
        ),
      ),
    ));
  }
}


