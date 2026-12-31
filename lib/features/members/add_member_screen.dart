import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/phone_number.dart';
import '../../core/widgets/primary_button.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/duration_localization.dart';
import '../../models/authorization.dart';
import '../../models/enums.dart';
import '../../models/subscription.dart';
import '../../services/member_service.dart';

class AddMemberScreen extends StatefulWidget {
  final MemberService memberService;
  final Authorization authorization;
  final DataRefreshBus dataBus;
  const AddMemberScreen({
    super.key,
    required this.memberService,
    required this.authorization,
    required this.dataBus,
  });

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  // Null until chosen. A super_junior must pick explicitly: gender can't be
  // changed after creation, and a silent default of "male" meant a forgotten
  // tap filed a woman under the wrong gender permanently (and hid her from
  // every junior account).
  Gender? _gender;
  String? _genderError;
  DateTime _startDate = DateTime.now();
  SubscriptionDuration _duration = SubscriptionDuration.oneMonth;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // A junior's created members are ALWAYS female — this isn't just a
    // default, the gender picker below is hidden entirely for a junior so
    // there is no UI path to choosing otherwise. The insert is rejected by
    // the database's RLS WITH CHECK clause regardless (see schema.sql),
    // so even a tampered request can't create a male record as junior.
    _gender = widget.authorization.lockedGenderForCreation;
  }

  DateTime get _endDatePreview =>
      Subscription.create(id: 'preview', startDate: _startDate, duration: _duration).endDate;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.brandRed,
                surface: AppColors.surfaceElevated,
              ),
        ),
        child: child!,
      ),
    );
    // The screen can be gone while the picker is open (e.g. the session ended).
    if (picked != null && mounted) setState(() => _startDate = picked);
  }

  Future<void> _save() async {
    if (_saving) return; // guards a fast double-tap during the async gaps below
    final strings = AppStrings.of(context);
    final formValid = _formKey.currentState!.validate();
    if (_gender == null) {
      setState(() => _genderError = strings.genderRequiredValidator);
    }
    final gender = _gender;
    if (!formValid || gender == null) return;

    final name = _nameController.text.trim();
    final phone = PhoneNumber.normalize(_phoneController.text);
    setState(() {
      _saving = true;
      _genderError = null;
    });

    try {
      // Warn (not block) when this looks like someone already registered:
      // same name, or same WhatsApp number.
      final matches = await Future.wait([
        widget.memberService.searchMembers(name),
        widget.memberService.searchMembers(phone),
      ]);
      final sameName =
          matches[0].where((m) => m.fullName.toLowerCase() == name.toLowerCase());
      final samePhone = matches[1]
          .where((m) => PhoneNumber.digitsOf(m.whatsAppNumber) == PhoneNumber.digitsOf(phone));

      String? warningTitle;
      String? warningMessage;
      if (sameName.isNotEmpty) {
        warningTitle = strings.nameExistsTitle;
        warningMessage = strings.nameExistsMessage(name);
      } else if (samePhone.isNotEmpty) {
        warningTitle = strings.phoneExistsTitle;
        warningMessage = strings.phoneExistsMessage(samePhone.first.fullName);
      }

      if (warningTitle != null) {
        if (!mounted) return;
        setState(() => _saving = false); // pause the lock while the user decides
        final proceed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppColors.surfaceElevated,
            title: Text(warningTitle!),
            content: Text(warningMessage!),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
              TextButton(
                  onPressed: () => Navigator.pop(context, true), child: Text(strings.addAnyway)),
            ],
          ),
        );
        if (proceed != true || !mounted) return;
        setState(() => _saving = true);
      }

      await widget.memberService.addMember(
        fullName: name,
        whatsAppNumber: phone,
        gender: gender,
        startDate: _startDate,
        duration: _duration,
      );
      // Before the `mounted` check on purpose: if the person left this
      // screen while the request ran, the member WAS added and the lists
      // still have to refresh.
      widget.dataBus.bump();
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.memberAddedSuccess(name)),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      // Deliberately generic for the person (never a raw Postgres/RLS
      // error), but logged for the developer. What was typed stays in the
      // form since nothing is cleared or popped on failure.
      debugPrint('Add member failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.saveMemberError),
          backgroundColor: AppColors.statusExpired,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Shows how the typed number will be stored (e.g. 01001234567 becomes
  /// +201001234567) once it is valid, so the person can check it at a glance.
  String? _phonePreview(AppStrings strings) {
    final text = _phoneController.text.trim();
    if (text.isEmpty || PhoneNumber.validate(text, strings) != null) return null;
    final normalized = PhoneNumber.normalize(text);
    return normalized == text ? null : strings.savedAsLabel(normalized);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return PopScope(
      // Leaving mid-save would hide the outcome of a write that is still running.
      canPop: !_saving,
      child: Scaffold(
      appBar: AppBar(title: Text(strings.addMemberTitle)),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, AppSpacing.xl),
            children: [
              Text(strings.fullNameLabel, style: AppTypography.caption()),
              const SizedBox(height: AppSpacing.xs),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(100)],
                decoration: InputDecoration(hintText: strings.fullNameHint),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? strings.fullNameValidator : null,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(strings.whatsAppNumberLabel, style: AppTypography.caption()),
              const SizedBox(height: AppSpacing.xs),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr, // keeps the leading '+' in place in RTL
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}), // refreshes the "saved as" line
                inputFormatters: [
                  // Digits (Latin or Arabic), +, spaces, dashes and brackets only.
                  FilteringTextInputFormatter.allow(
                      RegExp(r'[0-9\u0660-\u0669\u06F0-\u06F9+\-\s().]')),
                  LengthLimitingTextInputFormatter(24),
                ],
                decoration: InputDecoration(
                  hintText: strings.whatsAppNumberHint,
                  helperText: _phonePreview(strings),
                ),
                validator: (v) => PhoneNumber.validate(v, strings),
              ),
              const SizedBox(height: AppSpacing.md),
              if (widget.authorization.lockedGenderForCreation == null) ...[
                Text(strings.genderLabel, style: AppTypography.caption()),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: _GenderChip(
                        label: strings.male,
                        icon: Icons.male_rounded,
                        color: AppColors.menAccent,
                        selected: _gender == Gender.male,
                        onTap: () => setState(() {
                          _gender = Gender.male;
                          _genderError = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _GenderChip(
                        label: strings.female,
                        icon: Icons.female_rounded,
                        color: AppColors.womenAccent,
                        selected: _gender == Gender.female,
                        onTap: () => setState(() {
                          _gender = Gender.female;
                          _genderError = null;
                        }),
                      ),
                    ),
                  ],
                ),
                if (_genderError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(_genderError!,
                        style: AppTypography.caption(color: AppColors.statusExpired)),
                  ),
              ] else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.womenAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: AppColors.womenAccent.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.female_rounded, color: AppColors.womenAccent, size: 18),
                      const SizedBox(width: AppSpacing.sm),
                      Text(strings.femaleMember,
                          style: AppTypography.bodyStrong(color: AppColors.womenAccent)),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Text(strings.subscriptionStartDateLabel, style: AppTypography.caption()),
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
                      const Icon(Icons.calendar_today_rounded,
                          size: 18, color: AppColors.textMuted),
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
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.brandRedGlow,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.brandRedDim),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_available_rounded, color: AppColors.brandRed),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(strings.endsOnLabel, style: AppTypography.caption()),
                          Text(AppDateFormatter.mediumOf(context, _endDatePreview),
                              style: AppTypography.title()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(label: strings.saveMemberButton, onPressed: _save, loading: _saving),
            ],
          ),
        ),
      ),
    ));
  }
}

class _GenderChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _GenderChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: selected ? color : AppColors.divider),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : AppColors.textMuted),
            const SizedBox(height: 4),
            Text(label,
                style: AppTypography.bodyStrong(color: selected ? color : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}


