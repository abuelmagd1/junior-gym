import 'package:flutter/material.dart';
import '../../core/state/member_directory.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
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
import '../members/member_details_screen.dart';

/// Members whose subscription ends within the configured threshold, soonest first.
/// Reads the shared [MemberDirectory] (no private fetch), so opening it is
/// instant and it can never sit on an endless spinner: load failures are
/// handled by [DirectoryView].
class ExpiringScreen extends StatelessWidget {
  final MemberService memberService;
  final WhatsAppService whatsAppService;
  final SubscriptionCalculator calculator;
  final Authorization authorization;
  final DataRefreshBus dataBus;
  final MemberDirectory directory;

  const ExpiringScreen({
    super.key,
    required this.memberService,
    required this.whatsAppService,
    required this.calculator,
    required this.authorization,
    required this.dataBus,
    required this.directory,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.expiringSoonTitle)),
      body: SafeArea(
        top: false,
        child: DirectoryView(
          directory: directory,
          builder: (context, all) => AnimatedBuilder(
            animation: calculator,
            builder: (context, _) {
              final members = all
                  .where((m) => calculator.statusFor(m) == SubscriptionStatus.expiringSoon)
                  .toList()
                ..sort((a, b) => calculator
                    .daysUntilEnd(a.currentSubscription!)
                    .compareTo(calculator.daysUntilEnd(b.currentSubscription!)));

              return RefreshIndicator(
                onRefresh: directory.refresh,
                color: AppColors.brandRed,
                backgroundColor: AppColors.surface,
                child: members.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          EmptyState(
                            icon: Icons.event_available_rounded,
                            title: strings.nothingUrgentTitle,
                            message: strings.nothingUrgentMessage,
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding,
                            AppSpacing.md, AppSpacing.screenPadding, AppSpacing.xl),
                        itemCount: members.length,
                        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, i) {
                          final m = members[i];
                          return MemberTile(
                            key: ValueKey(m.id),
                            member: m,
                            calculator: calculator,
                            showCountdown: true,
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
                          );
                        },
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}
