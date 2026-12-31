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
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_card.dart';
import '../../l10n/app_strings.dart';
import '../../models/authorization.dart';
import '../../models/enums.dart';
import '../../models/member.dart';
import '../../services/member_service.dart';
import '../../services/whatsapp_service.dart';
import '../members/add_member_screen.dart';
import '../members/member_details_screen.dart';
import '../subscriptions/expired_screen.dart';
import '../subscriptions/expiring_screen.dart';

/// Dashboard. The Men/Women/Total cards aren't just hidden in the UI for a
/// junior: [directory] is filled through Supabase RLS, so for a junior it
/// already contains ONLY the rows that account may see. Hiding the "Men"
/// card below is presentation layered on top of that, not the enforcement.
///
/// All numbers come from the shared [MemberDirectory] (one load for the
/// whole session) instead of a private fetch, and the screen has no state of
/// its own to leak or dispose.
class HomeScreen extends StatelessWidget {
  final MemberService memberService;
  final WhatsAppService whatsAppService;
  final SubscriptionCalculator calculator;
  final Authorization authorization;
  final DataRefreshBus dataBus;
  final MemberDirectory directory;
  final VoidCallback onSeeMen;
  final VoidCallback onSeeWomen;

  const HomeScreen({
    super.key,
    required this.memberService,
    required this.whatsAppService,
    required this.calculator,
    required this.authorization,
    required this.dataBus,
    required this.directory,
    required this.onSeeMen,
    required this.onSeeWomen,
  });

  void _openMember(BuildContext context, Member member) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => MemberDetailsScreen(
        member: member,
        memberService: memberService,
        whatsAppService: whatsAppService,
        calculator: calculator,
        authorization: authorization,
        dataBus: dataBus,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isSuperJunior = authorization.isSuperJunior;
    final strings = AppStrings.of(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        // No manual refresh afterwards: Add Member bumps the data bus and
        // the directory reloads itself (a second explicit fetch used to
        // duplicate that request).
        onPressed: () => Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => AddMemberScreen(
              memberService: memberService,
              authorization: authorization,
              dataBus: dataBus,
            ),
          ),
        ),
        backgroundColor: AppColors.brandRed,
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.addMember),
      ),
      body: SafeArea(
        child: DirectoryView(
          directory: directory,
          // Rebuilds when Settings changes the expiring-soon threshold -
          // same calculator instance everywhere, no refetch.
          builder: (context, members) => AnimatedBuilder(
            animation: calculator,
            builder: (context, _) {
              final stats = _HomeStats.from(members, calculator);
              // The directory keeps members newest-first.
              final recentlyAdded = members.take(3).toList();

              final statCards = <Widget>[
                if (isSuperJunior)
                  StatCard(
                    label: strings.statMen,
                    value: stats.men,
                    accent: AppColors.menAccent,
                    icon: Icons.male_rounded,
                    onTap: onSeeMen,
                  ),
                StatCard(
                  label: isSuperJunior ? strings.statWomen : strings.statMembers,
                  value: stats.women,
                  accent: AppColors.womenAccent,
                  icon: Icons.female_rounded,
                  onTap: onSeeWomen,
                ),
                StatCard(
                  label: strings.statActive,
                  value: stats.active,
                  accent: AppColors.statusActive,
                  icon: Icons.check_circle_rounded,
                ),
                StatCard(
                  label: strings.statExpiring,
                  value: stats.expiringSoon.length,
                  accent: AppColors.statusExpiringSoon,
                  icon: Icons.schedule_rounded,
                ),
                StatCard(
                  label: strings.statExpired,
                  value: stats.expired,
                  accent: AppColors.statusExpired,
                  icon: Icons.cancel_rounded,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ExpiredScreen(
                      memberService: memberService,
                      whatsAppService: whatsAppService,
                      calculator: calculator,
                      authorization: authorization,
                      dataBus: dataBus,
                      directory: directory,
                    ),
                  )),
                ),
                if (isSuperJunior)
                  StatCard(
                    label: strings.statTotal,
                    value: members.length,
                    accent: AppColors.textPrimary,
                    icon: Icons.groups_rounded,
                  ),
              ];

              return RefreshIndicator(
                onRefresh: directory.refresh,
                color: AppColors.brandRed,
                backgroundColor: AppColors.surface,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.md,
                    AppSpacing.screenPadding,
                    120,
                  ),
                  children: [
                    const _Header(),
                    const SizedBox(height: AppSpacing.lg),
                    GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: AppSpacing.sm,
                        crossAxisSpacing: AppSpacing.sm,
                        // A fixed aspect ratio clipped the cards when the
                        // person uses a larger system font; the height now
                        // grows with the text scale.
                        mainAxisExtent: MediaQuery.textScalerOf(context).scale(104),
                      ),
                      children: statCards,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(
                      title: strings.expiringSoonSection,
                      actionLabel: stats.expiringSoon.isNotEmpty ? strings.viewAll : null,
                      onAction: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ExpiringScreen(
                          memberService: memberService,
                          whatsAppService: whatsAppService,
                          calculator: calculator,
                          authorization: authorization,
                          dataBus: dataBus,
                          directory: directory,
                        ),
                      )),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (stats.expiringSoon.isEmpty)
                      EmptyState(
                        icon: Icons.event_available_rounded,
                        title: strings.nothingUrgentTitle,
                        message: strings.nothingUrgentMessage,
                      )
                    else
                      ...stats.expiringSoon.take(4).map(
                            (m) => Padding(
                              key: ValueKey('expiring-${m.id}'),
                              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: MemberTile(
                                member: m,
                                calculator: calculator,
                                showCountdown: true,
                                onTap: () => _openMember(context, m),
                                onWhatsApp: () => launchWhatsAppChat(
                                    context, whatsAppService, m.whatsAppNumber),
                              ),
                            ),
                          ),
                    if (recentlyAdded.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xl),
                      SectionHeader(title: strings.recentlyAddedSection),
                      const SizedBox(height: AppSpacing.sm),
                      ...recentlyAdded.map(
                        (m) => Padding(
                          key: ValueKey('recent-${m.id}'),
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: MemberTile(
                            member: m,
                            calculator: calculator,
                            onTap: () => _openMember(context, m),
                            onWhatsApp: () => launchWhatsAppChat(
                                context, whatsAppService, m.whatsAppNumber),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Every dashboard number from a SINGLE pass over the member list (the old
/// code walked it five separate times and re-sorted a copy on each rebuild).
class _HomeStats {
  final int men;
  final int women;
  final int active;
  final int expired;
  final List<Member> expiringSoon; // soonest first

  const _HomeStats({
    required this.men,
    required this.women,
    required this.active,
    required this.expired,
    required this.expiringSoon,
  });

  factory _HomeStats.from(List<Member> members, SubscriptionCalculator calculator) {
    var men = 0, women = 0, active = 0, expired = 0;
    final expiring = <Member>[];
    for (final member in members) {
      if (member.gender == Gender.male) {
        men++;
      } else {
        women++;
      }
      switch (calculator.statusFor(member)) {
        case SubscriptionStatus.active:
          active++;
        case SubscriptionStatus.expiringSoon:
          expiring.add(member);
        case SubscriptionStatus.expired:
          expired++;
        case SubscriptionStatus.none:
          break;
      }
    }
    expiring.sort((a, b) => calculator
        .daysUntilEnd(a.currentSubscription!)
        .compareTo(calculator.daysUntilEnd(b.currentSubscription!)));
    return _HomeStats(
      men: men,
      women: women,
      active: active,
      expired: expired,
      expiringSoon: expiring,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.brandOverline, style: AppTypography.overline(color: AppColors.brandRedText)),
              const SizedBox(height: 2),
              Text(strings.dashboardTitle, style: AppTypography.displayLarge()),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.brandRed,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.fitness_center_rounded, color: Colors.white, size: 22),
        ),
      ],
    );
  }
}
