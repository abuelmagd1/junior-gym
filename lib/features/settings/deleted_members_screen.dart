import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/directory_view.dart' show LoadErrorState;
import '../../core/widgets/empty_state.dart';
import '../../l10n/app_strings.dart';
import '../../models/deleted_member.dart';
import '../../models/enums.dart';
import '../../services/member_service.dart';

/// The trash: members that were deleted, which a Super Junior can bring back or
/// erase for good. The list comes from the `list_deleted_members()` database
/// function, which returns nothing to anyone else - so this screen being
/// reachable by mistake would still show nobody's data.
class DeletedMembersScreen extends StatefulWidget {
  final MemberService memberService;
  final DataRefreshBus dataBus;

  const DeletedMembersScreen({
    super.key,
    required this.memberService,
    required this.dataBus,
  });

  @override
  State<DeletedMembersScreen> createState() => _DeletedMembersScreenState();
}

class _DeletedMembersScreenState extends State<DeletedMembersScreen> {
  late Future<List<DeletedMember>> _future = widget.memberService.getDeletedMembers();
  final Set<String> _busyIds = {};

  void _reload() {
    setState(() => _future = widget.memberService.getDeletedMembers());
  }

  Future<void> _restore(DeletedMember member) async {
    final strings = AppStrings.of(context);
    await _run(
      member,
      () => widget.memberService.restoreMember(member.id),
      strings.memberRestoredSuccess(member.fullName),
    );
  }

  Future<void> _purge(DeletedMember member) async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text(strings.purgeMemberTitle),
        content: Text(strings.purgeMemberMessage(member.fullName)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.purgeAction, style: const TextStyle(color: AppColors.brandRedText)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      member,
      () => widget.memberService.purgeMember(member.id),
      strings.memberPurgedSuccess,
    );
  }

  Future<void> _run(
    DeletedMember member,
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_busyIds.contains(member.id)) return;
    final strings = AppStrings.of(context);
    setState(() => _busyIds.add(member.id));
    try {
      await action();
      // Restoring changes the member lists; erasing does not, but one signal
      // is cheaper than deciding which.
      widget.dataBus.bump();
      if (!mounted) return;
      _busyIds.remove(member.id);
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(successMessage),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error, stack) {
      debugPrint('Deleted member action failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _busyIds.remove(member.id));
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
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.deletedMembersButton)),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<DeletedMember>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              debugPrint('Loading deleted members failed: ${snapshot.error}');
              return LoadErrorState(onRetry: () async => _reload());
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator(color: AppColors.brandRed));
            }
            final members = snapshot.data!;
            if (members.isEmpty) {
              return EmptyState(
                icon: Icons.delete_sweep_rounded,
                title: strings.noDeletedMembersTitle,
                message: strings.noDeletedMembersMessage,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.md,
                  AppSpacing.screenPadding, AppSpacing.xl),
              itemCount: members.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final m = members[index];
                final busy = _busyIds.contains(m.id);
                return Container(
                  key: ValueKey(m.id),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            m.gender == Gender.male ? Icons.male_rounded : Icons.female_rounded,
                            size: 18,
                            color: m.gender == Gender.male
                                ? AppColors.menAccent
                                : AppColors.womenAccent,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(m.fullName, style: AppTypography.bodyStrong()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.whatsAppNumber,
                        style: AppTypography.body(),
                        textDirection: TextDirection.ltr, // keep the leading '+' in RTL
                      ),
                      const SizedBox(height: 2),
                      Text(
                        strings.deletedOnLabel(AppDateFormatter.mediumOf(context, m.deletedAt)),
                        style: AppTypography.caption(),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: busy ? null : () => _restore(m),
                              icon: const Icon(Icons.restore_rounded, size: 18),
                              label: Text(strings.restoreAction),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: busy ? null : () => _purge(m),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.statusExpired),
                              ),
                              icon: const Icon(Icons.delete_forever_rounded,
                                  size: 18, color: AppColors.statusExpired),
                              label: Text(strings.purgeAction,
                                  style: const TextStyle(color: AppColors.brandRedText)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
