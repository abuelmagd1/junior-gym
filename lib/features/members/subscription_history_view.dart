import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/empty_state.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/duration_localization.dart';
import '../../models/authorization.dart';
import '../../models/member.dart';
import '../../models/subscription.dart';
import '../../services/member_service.dart';
import 'edit_subscription_dialog.dart';

enum _SubscriptionAction { edit, delete }

/// A member's subscription history. A Super Junior can also correct or remove
/// a record; every other role sees it read-only. The menu is presentation:
/// the database functions behind it (update_subscription / delete_subscription)
/// refuse anyone who is not an active Super Junior, and log every change.
class SubscriptionHistoryView extends StatefulWidget {
  final Member member;
  final MemberService memberService;
  final Authorization authorization;
  final DataRefreshBus dataBus;

  /// Called with the member as returned after a change, so the screen that
  /// opened this one shows the new current subscription straight away.
  final ValueChanged<Member> onMemberChanged;

  const SubscriptionHistoryView({
    super.key,
    required this.member,
    required this.memberService,
    required this.authorization,
    required this.dataBus,
    required this.onMemberChanged,
  });

  @override
  State<SubscriptionHistoryView> createState() => _SubscriptionHistoryViewState();
}

class _SubscriptionHistoryViewState extends State<SubscriptionHistoryView> {
  late Member _member = widget.member;
  bool _busy = false;

  Future<void> _edit(Subscription subscription) async {
    final strings = AppStrings.of(context);
    final edit = await showDialog<SubscriptionEdit>(
      context: context,
      builder: (_) => EditSubscriptionDialog(subscription: subscription),
    );
    if (edit == null || !mounted) return;
    await _run(
      () => widget.memberService.updateSubscription(
        memberId: _member.id,
        subscriptionId: subscription.id,
        startDate: edit.startDate,
        duration: edit.duration,
      ),
      strings.subscriptionUpdatedSuccess,
    );
  }

  Future<void> _delete(Subscription subscription) async {
    final strings = AppStrings.of(context);
    final period =
        '${AppDateFormatter.short(subscription.startDate)} → ${AppDateFormatter.short(subscription.endDate)}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text(strings.deleteSubscriptionTitle),
        content: Text(strings.deleteSubscriptionMessage(period)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.deleteSubscriptionAction,
                style: const TextStyle(color: AppColors.brandRedText)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      () => widget.memberService.deleteSubscription(
        memberId: _member.id,
        subscriptionId: subscription.id,
      ),
      strings.subscriptionDeletedSuccess,
    );
  }

  Future<void> _run(Future<Member> Function() action, String successMessage) async {
    if (_busy) return;
    final strings = AppStrings.of(context);
    setState(() => _busy = true);
    try {
      final updated = await action();
      // Before the `mounted` check: the change is saved even if this screen
      // was left meanwhile, so the lists must still refresh.
      widget.dataBus.bump();
      widget.onMemberChanged(updated);
      if (!mounted) return;
      setState(() {
        _member = updated;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(successMessage),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error, stack) {
      debugPrint('Subscription change failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.saveChangesError),
          backgroundColor: AppColors.statusExpired,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _member.currentSubscription;
    final past = _member.pastSubscriptions;
    final strings = AppStrings.of(context);
    final canManage = widget.authorization.canManageSubscriptions;

    _HistoryTile tile(Subscription s, {required bool isCurrent}) => _HistoryTile(
          subscription: s,
          isCurrent: isCurrent,
          strings: strings,
          onEdit: canManage && !_busy ? () => _edit(s) : null,
          onDelete: canManage && !_busy ? () => _delete(s) : null,
        );

    return Scaffold(
      appBar: AppBar(title: Text(strings.subscriptionHistoryTitle)),
      body: SafeArea(
        top: false,
        child: (current == null)
            ? EmptyState(
                icon: Icons.receipt_long_rounded,
                title: strings.noHistoryTitle,
                message: strings.noHistoryMessage,
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding,
                    AppSpacing.md, AppSpacing.screenPadding, AppSpacing.xl),
                children: [
                  if (_busy) const LinearProgressIndicator(minHeight: 2, color: AppColors.brandRed),
                  Text(strings.currentSectionLabel,
                      style: AppTypography.overline(color: AppColors.brandRedText)),
                  const SizedBox(height: AppSpacing.sm),
                  tile(current, isCurrent: true),
                  if (past.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(strings.pastPeriodsSectionLabel, style: AppTypography.overline()),
                    const SizedBox(height: AppSpacing.sm),
                    ...past.map((s) => Padding(
                          key: ValueKey(s.id),
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: tile(s, isCurrent: false),
                        )),
                  ],
                ],
              ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final Subscription subscription;
  final bool isCurrent;
  final AppStrings strings;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _HistoryTile({
    required this.subscription,
    required this.isCurrent,
    required this.strings,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isCurrent ? AppColors.brandRedGlow : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: isCurrent ? AppColors.brandRedDim : AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: isCurrent ? AppColors.brandRed : AppColors.textMuted,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppDateFormatter.monthYearOf(context, subscription.startDate),
                    style: AppTypography.caption()),
                const SizedBox(height: 2),
                Text(
                  '${AppDateFormatter.short(subscription.startDate)} → ${AppDateFormatter.short(subscription.endDate)}',
                  style: AppTypography.bodyStrong(),
                ),
                const SizedBox(height: 2),
                Text(subscription.duration.label(strings), style: AppTypography.body()),
              ],
            ),
          ),
          if (onEdit != null || onDelete != null)
            PopupMenuButton<_SubscriptionAction>(
              tooltip: strings.accountActionsTooltip,
              color: AppColors.surfaceElevated,
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary),
              onSelected: (action) {
                switch (action) {
                  case _SubscriptionAction.edit:
                    onEdit?.call();
                  case _SubscriptionAction.delete:
                    onDelete?.call();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _SubscriptionAction.edit,
                  child: Text(strings.editSubscriptionAction),
                ),
                PopupMenuItem(
                  value: _SubscriptionAction.delete,
                  child: Text(strings.deleteSubscriptionAction,
                      style: const TextStyle(color: AppColors.brandRedText)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
