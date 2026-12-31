import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/settings_store.dart';
import '../../core/utils/subscription_calculator.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/locale_controller.dart';
import '../../models/authorization.dart';
import '../../services/member_service.dart';
import '../../services/user_management_service.dart';
import 'deleted_members_screen.dart';
import 'manage_users_screen.dart';

class SettingsScreen extends StatefulWidget {
  final SubscriptionCalculator calculator;
  final VoidCallback onLogout;
  final Authorization authorization;
  final UserManagementService userManagementService;
  final String currentUserId;
  final LocaleController localeController;
  final MemberService memberService;
  final DataRefreshBus dataBus;

  const SettingsScreen({
    super.key,
    required this.calculator,
    required this.onLogout,
    required this.authorization,
    required this.userManagementService,
    required this.currentUserId,
    required this.localeController,
    required this.memberService,
    required this.dataBus,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late double _threshold = widget.calculator.expiringSoonThresholdDays.toDouble();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isArabic = widget.localeController.locale.languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(strings.settingsTitle)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, AppSpacing.xl),
          children: [
            Text(strings.subscriptionsSectionLabel, style: AppTypography.overline()),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.expirationWarningLabel, style: AppTypography.bodyStrong()),
                  const SizedBox(height: 4),
                  Text(strings.expirationWarningDescription, style: AppTypography.body()),
                  Slider(
                    value: _threshold,
                    min: SettingsStore.minThresholdDays.toDouble(),
                    max: SettingsStore.maxThresholdDays.toDouble(),
                    divisions: SettingsStore.maxThresholdDays - SettingsStore.minThresholdDays,
                    activeColor: AppColors.brandRed,
                    label: strings.daysLabel(_threshold.round()),
                    // Writes straight into the shared SubscriptionCalculator
                    // instance (AUDIT.md #9) — every screen listening to it
                    // (Home, Men, Women, Expiring, Expired) updates instantly,
                    // instead of this slider only changing local state.
                    onChanged: (v) {
                      setState(() => _threshold = v);
                      widget.calculator.expiringSoonThresholdDays = v.round();
                    },
                    // Saved once, when the finger lifts - not on every tick of
                    // the drag - so the choice survives a restart.
                    onChangeEnd: (v) => SettingsStore.saveThresholdDays(v.round()),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(strings.daysLabel(_threshold.round()),
                        style: AppTypography.bodyStrong(color: AppColors.brandRedText)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(strings.appearanceSectionLabel, style: AppTypography.overline()),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.divider),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.brandRed,
                title: Text(strings.darkThemeLabel, style: AppTypography.bodyStrong()),
                value: true,
                onChanged: null,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(strings.languageSectionLabel, style: AppTypography.overline()),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.divider),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.brandRed,
                // The label shown is always the OTHER language — tapping it
                // switches to that language. In Arabic (the app's default)
                // this reads "English"; after switching, it reads "العربية".
                title: Text(strings.languageLabel, style: AppTypography.bodyStrong()),
                value: !isArabic,
                onChanged: (switchToEnglish) {
                  widget.localeController.setLocale(Locale(switchToEnglish ? 'en' : 'ar'));
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // §33: only rendered for super_junior. Even if it weren't, the
            // screen it opens re-verifies server-side (see
            // manage_users_screen.dart) — this is presentation, not the
            // security boundary.
            if (widget.authorization.canManageUsers) ...[
              Text(strings.administrationSectionLabel, style: AppTypography.overline()),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.admin_panel_settings_rounded, size: 19),
                  label: Text(strings.manageUsersButton),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ManageUsersScreen(
                      userManagementService: widget.userManagementService,
                      currentUserId: widget.currentUserId,
                      onLogout: widget.onLogout,
                    ),
                  )),
                ),
              ),
              if (widget.authorization.canRestoreMembers) ...[
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.delete_sweep_rounded, size: 19),
                    label: Text(strings.deletedMembersButton),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => DeletedMembersScreen(
                        memberService: widget.memberService,
                        dataBus: widget.dataBus,
                      ),
                    )),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
            Text(strings.accountSectionLabel, style: AppTypography.overline()),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout_rounded, size: 19, color: AppColors.statusExpired),
                label: Text(strings.logOutButton, style: const TextStyle(color: AppColors.brandRedText)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.statusExpired),
                ),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: AppColors.surfaceElevated,
                      title: Text(strings.logOutConfirmTitle),
                      content: Text(strings.logOutConfirmMessage),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(strings.cancel)),
                        TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(strings.logOutButton)),
                      ],
                    ),
                  );
                  if (confirmed == true) widget.onLogout();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}


