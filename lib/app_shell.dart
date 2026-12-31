import 'package:flutter/material.dart';
import 'core/state/member_directory.dart';
import 'core/utils/data_refresh_bus.dart';
import 'core/utils/subscription_calculator.dart';
import 'l10n/app_strings.dart';
import 'l10n/locale_controller.dart';
import 'models/authorization.dart';
import 'models/enums.dart';
import 'services/member_service.dart';
import 'services/user_management_service.dart';
import 'services/whatsapp_service.dart';
import 'features/home/home_screen.dart';
import 'features/members/members_list_screen.dart';
import 'features/search/search_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/statistics/statistics_screen.dart';

/// Every tab the shell can show. Navigation, the bottom bar and the screens
/// are all derived from ONE ordered list of these, so the index of a tab is
/// never computed by hand (the old code repeated `isSuperJunior ? 1 : 0`
/// style arithmetic in several places, one wrong number away from opening
/// the wrong tab).
enum _AppTab { home, men, women, search, settings, statistics }

/// Bottom navigation shell. The Men tab simply doesn't exist for a junior -
/// this is UI-layer hiding, which is only ONE layer: even if a junior somehow
/// reached MembersListScreen for Gender.male directly, its own authorization
/// check refuses to query, and Supabase RLS would return zero rows regardless.
class AppShell extends StatefulWidget {
  final MemberService memberService;
  final WhatsAppService whatsAppService;
  final SubscriptionCalculator calculator;
  final DataRefreshBus dataBus;
  final Authorization authorization;
  final UserManagementService userManagementService;
  final String currentUserId;
  final LocaleController localeController;
  final VoidCallback onLogout;

  const AppShell({
    super.key,
    required this.memberService,
    required this.whatsAppService,
    required this.calculator,
    required this.dataBus,
    required this.authorization,
    required this.userManagementService,
    required this.currentUserId,
    required this.localeController,
    required this.onLogout,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Statistics is appended LAST so it never shifts the positions of the
  // tabs the Home shortcuts point at.
  static const _superJuniorTabs = [
    _AppTab.home,
    _AppTab.men,
    _AppTab.women,
    _AppTab.search,
    _AppTab.settings,
    _AppTab.statistics,
  ];
  static const _juniorTabs = [
    _AppTab.home,
    _AppTab.women,
    _AppTab.search,
    _AppTab.settings,
  ];

  /// The single, session-scoped member list every screen reads. It lives and
  /// dies with this shell (which is keyed to user + role), so a logout or a
  /// role change can never leak one account's members into the next.
  late final MemberDirectory _directory =
      MemberDirectory(service: widget.memberService, bus: widget.dataBus);

  late List<_AppTab> _tabs = _tabsFor(widget.authorization);
  int _index = 0;

  /// Tabs whose screen has been opened at least once. A tab's screen is
  /// created on FIRST visit and then kept alive. Building all of them up
  /// front made every launch (and every data-refresh bump) fetch the member
  /// list several times over for screens nobody had opened.
  final Set<_AppTab> _visited = {_AppTab.home};

  /// Screen widgets are cached so a tab switch (`setState`) hands each
  /// child the SAME widget instance and Flutter skips rebuilding it. The
  /// cache is dropped when the language changes because titles depend on it.
  final Map<_AppTab, Widget> _screenCache = {};
  Locale? _cachedLocale;

  static List<_AppTab> _tabsFor(Authorization authorization) =>
      authorization.isSuperJunior ? _superJuniorTabs : _juniorTabs;

  @override
  void initState() {
    super.initState();
    _directory.ensureLoaded();
  }

  @override
  void dispose() {
    _directory.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_cachedLocale != locale) {
      _cachedLocale = locale;
      _screenCache.clear();
    }
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authorization.isSuperJunior != widget.authorization.isSuperJunior) {
      _tabs = _tabsFor(widget.authorization);
      _index = 0;
      _visited
        ..clear()
        ..add(_AppTab.home);
    }
    _screenCache.clear();
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      _visited.add(_tabs[index]);
    });
  }

  void _goTo(_AppTab tab) {
    final index = _tabs.indexOf(tab);
    if (index >= 0) _select(index);
  }

  Widget _screenFor(_AppTab tab, AppStrings strings) {
    return _screenCache.putIfAbsent(tab, () {
      switch (tab) {
        case _AppTab.home:
          return HomeScreen(
            memberService: widget.memberService,
            whatsAppService: widget.whatsAppService,
            calculator: widget.calculator,
            authorization: widget.authorization,
            dataBus: widget.dataBus,
            directory: _directory,
            onSeeMen: () => _goTo(_AppTab.men),
            onSeeWomen: () => _goTo(_AppTab.women),
          );
        case _AppTab.men:
          return MembersListScreen(
            gender: Gender.male,
            title: strings.navMen,
            memberService: widget.memberService,
            whatsAppService: widget.whatsAppService,
            calculator: widget.calculator,
            authorization: widget.authorization,
            dataBus: widget.dataBus,
            directory: _directory,
          );
        case _AppTab.women:
          return MembersListScreen(
            gender: Gender.female,
            title: strings.navWomen,
            memberService: widget.memberService,
            whatsAppService: widget.whatsAppService,
            calculator: widget.calculator,
            authorization: widget.authorization,
            dataBus: widget.dataBus,
            directory: _directory,
          );
        case _AppTab.search:
          return SearchScreen(
            memberService: widget.memberService,
            whatsAppService: widget.whatsAppService,
            calculator: widget.calculator,
            authorization: widget.authorization,
            dataBus: widget.dataBus,
          );
        case _AppTab.settings:
          return SettingsScreen(
            calculator: widget.calculator,
            onLogout: widget.onLogout,
            authorization: widget.authorization,
            userManagementService: widget.userManagementService,
            currentUserId: widget.currentUserId,
            localeController: widget.localeController,
            memberService: widget.memberService,
            dataBus: widget.dataBus,
          );
        case _AppTab.statistics:
          return StatisticsScreen(
            memberService: widget.memberService,
            whatsAppService: widget.whatsAppService,
            calculator: widget.calculator,
            authorization: widget.authorization,
            dataBus: widget.dataBus,
            directory: _directory,
          );
      }
    });
  }

  BottomNavigationBarItem _navItem(_AppTab tab, AppStrings strings) {
    switch (tab) {
      case _AppTab.home:
        return BottomNavigationBarItem(
            icon: const Icon(Icons.space_dashboard_rounded), label: strings.navHome);
      case _AppTab.men:
        return BottomNavigationBarItem(
            icon: const Icon(Icons.male_rounded), label: strings.navMen);
      case _AppTab.women:
        return BottomNavigationBarItem(
            icon: const Icon(Icons.female_rounded), label: strings.navWomen);
      case _AppTab.search:
        return BottomNavigationBarItem(
            icon: const Icon(Icons.search_rounded), label: strings.navSearch);
      case _AppTab.settings:
        return BottomNavigationBarItem(
            icon: const Icon(Icons.settings_rounded), label: strings.navSettings);
      case _AppTab.statistics:
        return BottomNavigationBarItem(
            icon: const Icon(Icons.bar_chart_rounded), label: strings.navStatistics);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (final tab in _tabs)
            _visited.contains(tab) ? _screenFor(tab, strings) : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: _select,
        items: [for (final tab in _tabs) _navItem(tab, strings)],
      ),
    );
  }
}
