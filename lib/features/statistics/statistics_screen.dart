import 'package:flutter/material.dart';
import '../../core/state/member_directory.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/csv_export.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/phone_number.dart';
import '../../core/utils/subscription_calculator.dart';
import '../../core/utils/whatsapp_launcher.dart';
import '../../core/widgets/app_search_field.dart';
import '../../core/widgets/directory_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/member_tile.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/duration_localization.dart';
import '../../models/authorization.dart';
import '../../models/enums.dart';
import '../../models/member.dart';
import '../../services/member_service.dart';
import '../../services/whatsapp_service.dart';
import '../members/member_details_screen.dart';
import 'period_range.dart';

class StatisticsScreen extends StatefulWidget {
  final MemberService memberService;
  final WhatsAppService whatsAppService;
  final SubscriptionCalculator calculator;
  final Authorization authorization;
  final DataRefreshBus dataBus;
  final MemberDirectory directory;

  const StatisticsScreen({
    super.key,
    required this.memberService,
    required this.whatsAppService,
    required this.calculator,
    required this.authorization,
    required this.dataBus,
    required this.directory,
  });

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

/// Everything the screen shows, computed from the member list in ONE pass.
class _Stats {
  final List<Member> periodMembers; // newest first
  final int previousMembers;
  final int subscriptions;
  final int previousSubscriptions;
  final int active;
  final int expiring;
  final int expired;
  final int men;
  final int women;
  final List<MapEntry<SubscriptionDuration, int>> rankedDurations;

  const _Stats({
    required this.periodMembers,
    required this.previousMembers,
    required this.subscriptions,
    required this.previousSubscriptions,
    required this.active,
    required this.expiring,
    required this.expired,
    required this.men,
    required this.women,
    required this.rankedDurations,
  });

  factory _Stats.compute(
    List<Member> all,
    PeriodRange range,
    SubscriptionCalculator calculator,
  ) {
    final previous = range.previous;
    final periodMembers = <Member>[];
    var previousMembers = 0, subscriptions = 0, previousSubscriptions = 0;
    var active = 0, expiring = 0, expired = 0, men = 0, women = 0;
    final durationCounts = <SubscriptionDuration, int>{};

    for (final member in all) {
      if (range.contains(member.createdAt)) {
        periodMembers.add(member);
        if (member.gender == Gender.male) {
          men++;
        } else {
          women++;
        }
      } else if (previous.contains(member.createdAt)) {
        previousMembers++;
      }

      switch (calculator.statusFor(member)) {
        case SubscriptionStatus.active:
          active++;
        case SubscriptionStatus.expiringSoon:
          expiring++;
        case SubscriptionStatus.expired:
          expired++;
        case SubscriptionStatus.none:
          break;
      }

      // Every subscription record (new sign-ups AND renewals) whose start
      // date falls in the period.
      for (final sub in member.subscriptionHistory) {
        if (range.contains(sub.startDate)) {
          subscriptions++;
          durationCounts[sub.duration] = (durationCounts[sub.duration] ?? 0) + 1;
        } else if (previous.contains(sub.startDate)) {
          previousSubscriptions++;
        }
      }
    }

    periodMembers.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _Stats(
      periodMembers: periodMembers,
      previousMembers: previousMembers,
      subscriptions: subscriptions,
      previousSubscriptions: previousSubscriptions,
      active: active,
      expiring: expiring,
      expired: expired,
      men: men,
      women: women,
      rankedDurations: durationCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)),
    );
  }
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  PeriodType _periodType = PeriodType.thisMonth;
  DateTime? _customStart;
  DateTime? _customEnd;
  String _memberSearch = '';
  final _searchController = TextEditingController();

  // The statistics are only recomputed when their inputs change. Typing in
  // the member search box rebuilds this screen on every keystroke, and
  // recomputing everything for each letter is wasted work on a large list.
  _Stats? _stats;
  List<Member>? _statsMembers;
  PeriodRange? _statsRange;
  int? _statsThreshold;
  DateTime? _statsToday;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  _Stats _statsFor(List<Member> all, PeriodRange range) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final threshold = widget.calculator.expiringSoonThresholdDays;
    final cached = _stats;
    if (cached != null &&
        identical(_statsMembers, all) &&
        _statsRange == range &&
        _statsThreshold == threshold &&
        _statsToday == today) {
      return cached;
    }
    final fresh = _Stats.compute(all, range, widget.calculator);
    _stats = fresh;
    _statsMembers = all;
    _statsRange = range;
    _statsThreshold = threshold;
    _statsToday = today;
    return fresh;
  }

  /// Simple, honest percentage change. Starting from zero reads as "+100%"
  /// (a plain "new activity" signal) rather than an undefined/infinite value.
  int? _pctChange(int current, int previous) {
    if (previous == 0) return current == 0 ? 0 : 100;
    return (((current - previous) / previous) * 100).round();
  }

  Future<void> _pickCustomDate({required bool isStart}) async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (_customStart ?? now) : (_customEnd ?? now),
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      builder: (context, child) => Theme(
        data: Theme.of(context)
            .copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: AppColors.brandRed)),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final day = DateTime(picked.year, picked.month, picked.day);
    setState(() {
      // Keep the two ends in order: picking a start after the end (or an end
      // before the start) moves the other end along instead of producing an
      // empty or negative range.
      if (isStart) {
        _customStart = day;
        final end = _customEnd;
        if (end != null && end.isBefore(day)) _customEnd = day;
      } else {
        _customEnd = day;
        final start = _customStart ?? monthStart;
        if (start.isAfter(day)) _customStart = day;
      }
    });
  }

  String _isoDay(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// The share sheet needs an anchor rectangle on iPad.
  Rect? _originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _export(
    List<Member> periodMembers,
    PeriodRange range,
    AppStrings strings,
    Rect? origin,
  ) async {
    try {
      await CsvExporter.shareCsv(
        fileName: 'junior_gym_statistics_${_isoDay(range.start)}_${_isoDay(range.lastDay)}',
        sharePositionOrigin: origin,
        headers: [
          strings.fullNameLabel,
          strings.genderLabel,
          strings.subscriptionStartInfoLabel,
          strings.durationInfoLabel,
          strings.whatsAppNumberInfoLabel,
        ],
        rows: periodMembers.map((m) {
          final current = m.currentSubscription;
          return [
            m.fullName,
            m.gender == Gender.male ? strings.male : strings.female,
            current != null ? AppDateFormatter.short(current.startDate) : '-',
            current?.duration.label(strings) ?? '-',
            m.whatsAppNumber,
          ];
        }).toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.csvExportedSuccess),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error, stack) {
      debugPrint('CSV export failed: $error\n$stack');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.csvExportError),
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
      appBar: AppBar(title: Text(strings.statisticsTitle)),
      body: SafeArea(
        top: false,
        child: DirectoryView(
          directory: widget.directory,
          builder: (context, allMembers) => AnimatedBuilder(
            animation: widget.calculator,
            builder: (context, _) {
              final range = PeriodRange.of(
                _periodType,
                now: DateTime.now(),
                customStart: _customStart,
                customEnd: _customEnd,
              );
              final stats = _statsFor(allMembers, range);

              final query = _memberSearch.trim();
              final queryDigits = PhoneNumber.searchDigits(query);
              final lowered = query.toLowerCase();
              final filtered = query.isEmpty
                  ? stats.periodMembers
                  : stats.periodMembers
                      .where((m) =>
                          m.fullName.toLowerCase().contains(lowered) ||
                          (queryDigits.length >= 3 &&
                              PhoneNumber.digitsOf(m.whatsAppNumber).contains(queryDigits)))
                      .toList();

              final maxDurationCount =
                  stats.rankedDurations.isNotEmpty ? stats.rankedDurations.first.value : 1;
              final maxGenderCount =
                  [stats.men, stats.women, 1].reduce((a, b) => a > b ? a : b);

              // Everything above the member rows. Only the member rows can be
              // long, so only they are built lazily below.
              final header = <Widget>[
                _PeriodSelector(
                  selected: _periodType,
                  strings: strings,
                  onSelect: (p) => setState(() => _periodType = p),
                ),
                if (_periodType == PeriodType.custom) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _DateField(
                          label: strings.fromDateLabel,
                          date: _customStart,
                          onTap: () => _pickCustomDate(isStart: true),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _DateField(
                          label: strings.toDateLabel,
                          date: _customEnd,
                          onTap: () => _pickCustomDate(isStart: false),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  strings.periodShownLabel(
                    '${AppDateFormatter.short(range.start)} → ${AppDateFormatter.short(range.lastDay)}',
                  ),
                  style: AppTypography.caption(),
                ),
                const SizedBox(height: 2),
                Text(strings.comparedToPreviousPeriod, style: AppTypography.caption()),
                const SizedBox(height: AppSpacing.lg),
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                    // Grows with the system font size instead of clipping.
                    mainAxisExtent: MediaQuery.textScalerOf(context).scale(104),
                  ),
                  children: [
                    _MiniStatCard(
                      label: strings.statNewMembers,
                      value: stats.periodMembers.length,
                      delta: _pctChange(stats.periodMembers.length, stats.previousMembers),
                      accent: AppColors.brandRed,
                      icon: Icons.person_add_alt_1_rounded,
                    ),
                    _MiniStatCard(
                      label: strings.statNewSubscriptions,
                      value: stats.subscriptions,
                      delta: _pctChange(stats.subscriptions, stats.previousSubscriptions),
                      accent: AppColors.statusActive,
                      icon: Icons.autorenew_rounded,
                    ),
                    _MiniStatCard(
                      label: strings.statActiveNow,
                      value: stats.active,
                      delta: null,
                      accent: AppColors.statusActive,
                      icon: Icons.check_circle_rounded,
                    ),
                    _MiniStatCard(
                      label: strings.statExpiringNow,
                      value: stats.expiring,
                      delta: null,
                      accent: AppColors.statusExpiringSoon,
                      icon: Icons.schedule_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _MiniStatCard(
                  label: strings.statExpiredNow,
                  value: stats.expired,
                  delta: null,
                  accent: AppColors.statusExpired,
                  icon: Icons.cancel_rounded,
                  fullWidth: true,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(strings.popularDurationsSection, style: AppTypography.headline()),
                const SizedBox(height: AppSpacing.sm),
                if (stats.rankedDurations.isEmpty)
                  EmptyState(
                    icon: Icons.bar_chart_rounded,
                    title: strings.noDataInPeriod,
                    message: '',
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      children: stats.rankedDurations.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(entry.key.label(strings), style: AppTypography.bodyStrong()),
                                  Text(strings.orderCountLabel(entry.value),
                                      style: AppTypography.caption()),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                child: LinearProgressIndicator(
                                  value: entry.value / maxDurationCount,
                                  minHeight: 8,
                                  backgroundColor: AppColors.surfaceOverlay,
                                  valueColor: const AlwaysStoppedAnimation(AppColors.brandRed),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xl),
                Text(strings.genderBreakdownSection, style: AppTypography.headline()),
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
                      _GenderBar(
                        label: strings.statMen,
                        count: stats.men,
                        max: maxGenderCount,
                        color: AppColors.menAccent,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _GenderBar(
                        label: strings.statWomen,
                        count: stats.women,
                        max: maxGenderCount,
                        color: AppColors.womenAccent,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(strings.newMembersInPeriodSection,
                          style: AppTypography.headline()),
                    ),
                    Builder(
                      builder: (buttonContext) => TextButton.icon(
                        onPressed: stats.periodMembers.isEmpty
                            ? null
                            : () => _export(stats.periodMembers, range, strings,
                                _originOf(buttonContext)),
                        icon: const Icon(Icons.ios_share_rounded, size: 16),
                        label: Text(strings.exportCsvButton),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                AppSearchField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _memberSearch = v),
                  hintText: strings.periodMemberSearchHint,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (stats.periodMembers.isEmpty)
                  EmptyState(
                    icon: Icons.person_off_rounded,
                    title: strings.noDataInPeriod,
                    message: '',
                  )
                else if (filtered.isEmpty)
                  EmptyState(
                    icon: Icons.search_off_rounded,
                    title: strings.noMatchingMembers,
                    message: '',
                  ),
              ];

              return RefreshIndicator(
                onRefresh: widget.directory.refresh,
                color: AppColors.brandRed,
                backgroundColor: AppColors.surface,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.md,
                      AppSpacing.screenPadding, AppSpacing.xl),
                  itemCount: header.length + filtered.length,
                  itemBuilder: (context, index) {
                    if (index < header.length) return header[index];
                    final m = filtered[index - header.length];
                    return Padding(
                      key: ValueKey(m.id),
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: MemberTile(
                        member: m,
                        calculator: widget.calculator,
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => MemberDetailsScreen(
                            member: m,
                            memberService: widget.memberService,
                            whatsAppService: widget.whatsAppService,
                            calculator: widget.calculator,
                            authorization: widget.authorization,
                            dataBus: widget.dataBus,
                          ),
                        )),
                        onWhatsApp: () =>
                            launchWhatsAppChat(context, widget.whatsAppService, m.whatsAppNumber),
                      ),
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

class _PeriodSelector extends StatelessWidget {
  final PeriodType selected;
  final AppStrings strings;
  final ValueChanged<PeriodType> onSelect;

  const _PeriodSelector({required this.selected, required this.strings, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final options = {
      PeriodType.today: strings.periodToday,
      PeriodType.last7Days: strings.periodLast7Days,
      PeriodType.thisMonth: strings.periodThisMonth,
      PeriodType.custom: strings.periodCustom,
    };
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: options.entries.map((e) {
        final isSelected = e.key == selected;
        return ChoiceChip(
          label: Text(e.value),
          selected: isSelected,
          onSelected: (_) => onSelect(e.key),
          selectedColor: AppColors.brandRed,
          backgroundColor: AppColors.surface,
          side: BorderSide(color: isSelected ? AppColors.brandRed : AppColors.divider),
          labelStyle: AppTypography.bodyStrong(
              color: isSelected ? Colors.white : AppColors.textSecondary),
        );
      }).toList(),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  const _DateField({required this.label, required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTypography.caption()),
            Text(
              date != null ? AppDateFormatter.short(date!) : '—',
              style: AppTypography.bodyStrong(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final int value;
  final int? delta;
  final Color accent;
  final IconData icon;
  final bool fullWidth;

  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.delta,
    required this.accent,
    required this.icon,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 18, color: accent),
              if (delta != null) _DeltaBadge(value: delta!),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text('$value', style: AppTypography.statNumber(color: accent)),
          ),
          Text(label, style: AppTypography.caption(), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _DeltaBadge extends StatelessWidget {
  final int value;
  const _DeltaBadge({required this.value});

  @override
  Widget build(BuildContext context) {
    if (value == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.surfaceOverlay,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text('0%', style: AppTypography.caption()),
      );
    }
    final up = value > 0;
    final color = up ? AppColors.statusActive : AppColors.statusExpired;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: up ? AppColors.statusActiveDim : AppColors.statusExpiredDim,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        '${up ? '▲' : '▼'} ${value.abs()}%',
        style: AppTypography.caption(color: color),
      ),
    );
  }
}

class _GenderBar extends StatelessWidget {
  final String label;
  final int count;
  final int max;
  final Color color;

  const _GenderBar({required this.label, required this.count, required this.max, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTypography.bodyStrong()),
            Text('$count', style: AppTypography.bodyStrong(color: color)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: max == 0 ? 0 : count / max,
            minHeight: 8,
            backgroundColor: AppColors.surfaceOverlay,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}


