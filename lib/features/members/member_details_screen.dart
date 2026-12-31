import 'package:flutter/material.dart';
import '../../core/utils/whatsapp_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/initials.dart';
import '../../core/utils/subscription_calculator.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/whatsapp_button.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/duration_localization.dart';
import '../../models/authorization.dart';
import '../../models/enums.dart';
import '../../models/member.dart';
import '../../services/member_service.dart';
import '../../services/whatsapp_service.dart';
import 'edit_member_screen.dart';
import 'renew_subscription_screen.dart';
import 'subscription_history_view.dart';

class MemberDetailsScreen extends StatefulWidget {
  final Member member;
  final MemberService memberService;
  final WhatsAppService whatsAppService;
  final SubscriptionCalculator calculator;
  final Authorization authorization;
  final DataRefreshBus dataBus;

  const MemberDetailsScreen({
    super.key,
    required this.member,
    required this.memberService,
    required this.whatsAppService,
    required this.calculator,
    required this.authorization,
    required this.dataBus,
  });

  @override
  State<MemberDetailsScreen> createState() => _MemberDetailsScreenState();
}

class _MemberDetailsScreenState extends State<MemberDetailsScreen> {
  late Member _member;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _member = widget.member;
  }

  Color get _genderAccent =>
      _member.gender == Gender.male ? AppColors.menAccent : AppColors.womenAccent;

  Future<void> _delete() async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text(strings.deleteMemberTitle),
        content: Text(strings.deleteMemberMessage(_member.fullName)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.delete, style: const TextStyle(color: AppColors.brandRedText)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await widget.memberService.softDeleteMember(_member.id);
      widget.dataBus.bump();
      if (!mounted) return;
      // Previously this popped with zero feedback — a successful delete
      // looked identical to nothing happening. ScaffoldMessenger persists
      // across the route pop below (same proven pattern as Add/Edit
      // Member), so this confirmation shows over whichever list screen
      // the person lands back on.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.memberDeletedSuccess(_member.fullName)),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(); // back to whichever list opened this screen
    } catch (error, stack) {
      debugPrint('Delete member failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.deleteMemberError),
          backgroundColor: AppColors.statusExpired,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    // Defense-in-depth (§10/§11): this screen can only be pushed with a
    // Member object already in hand — there's no route that fetches a
    // member by a raw ID a junior could tamper with — but if it were ever
    // reached for a gender outside this account's scope, refuse to render
    // any of that member's data rather than trust the caller.
    if (!widget.authorization.canView(_member.gender)) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.memberDetailsTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              strings.notAuthorizedForMember,
              style: const TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final current = _member.currentSubscription;
    final status = widget.calculator.statusFor(_member);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.memberDetailsTitle),
        actions: [
          if (widget.authorization.canEdit(_member.gender))
            IconButton(
              icon: const Icon(Icons.edit_rounded),
              tooltip: strings.editTooltip,
              onPressed: () async {
                final updated = await Navigator.of(context).push<Member>(
                  MaterialPageRoute(
                    builder: (_) => EditMemberScreen(
                      member: _member,
                      memberService: widget.memberService,
                      dataBus: widget.dataBus,
                    ),
                  ),
                );
                if (updated != null && mounted) setState(() => _member = updated);
              },
            ),
          if (widget.authorization.canDelete(_member.gender))
            IconButton(
              icon: _deleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.statusExpired),
                    )
                  : const Icon(Icons.delete_outline_rounded, color: AppColors.statusExpired),
              tooltip: strings.deleteTooltip,
              onPressed: _deleting ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, AppSpacing.xl),
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _genderAccent.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                      border: Border.all(color: _genderAccent, width: 2),
                    ),
                    child: Text(
                      initialsOf(_member.fullName),
                      style: AppTypography.displayLarge(color: _genderAccent),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(_member.fullName, style: AppTypography.headline()),
                  const SizedBox(height: 4),
                  Text(
                    _member.gender == Gender.male ? strings.maleMember : strings.femaleMember,
                    style: AppTypography.caption(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  StatusBadge(status: status),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            WhatsAppButton(
              size: WhatsAppButtonSize.full,
              onTap: () => launchWhatsAppChat(context, widget.whatsAppService, _member.whatsAppNumber),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                children: [
                  _InfoRow(
                    label: strings.whatsAppNumberInfoLabel,
                    value: _member.whatsAppNumber,
                    ltrValue: true,
                  ),
                  const Divider(height: AppSpacing.lg),
                  _InfoRow(
                    label: strings.subscriptionStartInfoLabel,
                    value: current != null ? AppDateFormatter.mediumOf(context, current.startDate) : '—',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _InfoRow(
                    label: strings.subscriptionEndInfoLabel,
                    value: current != null ? AppDateFormatter.mediumOf(context, current.endDate) : '—',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _InfoRow(
                    label: strings.durationInfoLabel,
                    value: current?.duration.label(strings) ?? '—',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _InfoRow(
                    label: strings.remainingInfoLabel,
                    value: widget.calculator.remainingDaysText(_member, strings),
                    valueColor: status == SubscriptionStatus.expired
                        ? AppColors.statusExpired
                        : status == SubscriptionStatus.expiringSoon
                            ? AppColors.statusExpiringSoon
                            : AppColors.statusActive,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (widget.authorization.canEdit(_member.gender))
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.autorenew_rounded, size: 19),
                      label: Text(strings.renewButton),
                      onPressed: () async {
                        final renewed = await Navigator.of(context).push<Member>(
                          MaterialPageRoute(
                            builder: (_) => RenewSubscriptionScreen(
                              member: _member,
                              memberService: widget.memberService,
                              dataBus: widget.dataBus,
                            ),
                          ),
                        );
                        if (renewed != null && mounted) setState(() => _member = renewed);
                      },
                    ),
                  ),
                if (widget.authorization.canEdit(_member.gender))
                  const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.history_rounded, size: 19),
                    label: Text(strings.historyButton),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => SubscriptionHistoryView(
                        member: _member,
                        memberService: widget.memberService,
                        authorization: widget.authorization,
                        dataBus: widget.dataBus,
                        onMemberChanged: (updated) {
                          if (mounted) setState(() => _member = updated);
                        },
                      ),
                    )),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  /// Show the value left-to-right even inside the Arabic layout. A phone
  /// number such as "+201001234567" is otherwise reordered by the
  /// bidirectional algorithm and the '+' jumps to the wrong end.
  final bool ltrValue;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.ltrValue = false,
  });

  @override
  Widget build(BuildContext context) {
    final pageIsRtl = Directionality.of(context) == TextDirection.rtl;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.body()),
        const SizedBox(width: AppSpacing.sm),
        // Flexible: a long value wraps instead of overflowing the row at
        // large font sizes.
        Flexible(
          child: Text(
            value,
            style: AppTypography.bodyStrong(color: valueColor),
            textDirection: ltrValue ? TextDirection.ltr : null,
            textAlign: ltrValue
                ? (pageIsRtl ? TextAlign.left : TextAlign.right)
                : TextAlign.end,
          ),
        ),
      ],
    );
  }
}
