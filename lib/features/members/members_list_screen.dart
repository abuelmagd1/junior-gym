import 'package:flutter/material.dart';
import '../../core/state/member_directory.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/subscription_calculator.dart';
import '../../core/utils/whatsapp_launcher.dart';
import '../../core/widgets/directory_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/member_tile.dart';
import '../../l10n/app_strings.dart';
import '../../models/authorization.dart';
import '../../models/enums.dart';
import '../../services/member_service.dart';
import '../../services/whatsapp_service.dart';
import 'member_details_screen.dart';

/// Shared Men/Women screen (same design system, only the dataset changes).
///
/// The members come from the shared [MemberDirectory], which is filled
/// through Supabase RLS - so for a junior the directory never contains a male
/// row, whatever this screen is asked to show. [authorization] is still
/// checked defensively: if this screen is ever reached for a gender the
/// current role can't view, it shows a forbidden state instead of data. The
/// real backstop is the RLS policy.
///
/// The list is built lazily (`ListView.builder`): the old version created a
/// widget for EVERY member up front, which janks with a few thousand rows.
class MembersListScreen extends StatelessWidget {
  final Gender gender;
  final String title;
  final MemberService memberService;
  final WhatsAppService whatsAppService;
  final SubscriptionCalculator calculator;
  final Authorization authorization;
  final DataRefreshBus dataBus;
  final MemberDirectory directory;

  const MembersListScreen({
    super.key,
    required this.gender,
    required this.title,
    required this.memberService,
    required this.whatsAppService,
    required this.calculator,
    required this.authorization,
    required this.dataBus,
    required this.directory,
  });

  @override
  Widget build(BuildContext context) {
    final accent = gender == Gender.male ? AppColors.menAccent : AppColors.womenAccent;
    final strings = AppStrings.of(context);

    if (!authorization.canView(gender)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: EmptyState(
          icon: Icons.lock_rounded,
          title: strings.notAvailableTitle,
          message: strings.notAvailableMessage,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: DirectoryView(
          directory: directory,
          builder: (context, all) {
            final members = all.where((m) => m.gender == gender).toList();

            return RefreshIndicator(
              onRefresh: directory.refresh,
              color: AppColors.brandRed,
              backgroundColor: AppColors.surface,
              child: ListView.builder(
                // Lets pull-to-refresh work even when the list is short/empty.
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding, AppSpacing.sm, AppSpacing.screenPadding, AppSpacing.xl),
                // header + (members, or one empty-state row)
                itemCount: 1 + (members.isEmpty ? 1 : members.length),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(strings.memberCount(members.length), style: AppTypography.caption()),
                        ],
                      ),
                    );
                  }
                  if (members.isEmpty) {
                    return EmptyState(
                      icon: gender == Gender.male ? Icons.male_rounded : Icons.female_rounded,
                      title: strings.noMembersYetTitle,
                      message: strings.noMembersYetMessage,
                    );
                  }
                  final m = members[index - 1];
                  return Padding(
                    key: ValueKey(m.id),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: MemberTile(
                      member: m,
                      calculator: calculator,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => MemberDetailsScreen(
                          member: m,
                          memberService: memberService,
                          whatsAppService: whatsAppService,
                          calculator: calculator,
                          authorization: authorization,
                          dataBus: dataBus,
                        ),
                      )),
                      onWhatsApp: () =>
                          launchWhatsAppChat(context, whatsAppService, m.whatsAppNumber),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
