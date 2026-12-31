import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/phone_number.dart';
import '../../core/widgets/primary_button.dart';
import '../../l10n/app_strings.dart';
import '../../models/member.dart';
import '../../services/member_service.dart';

/// Fulfils the "Edit Member" permission listed in the access matrix for
/// both roles (a junior can edit her own female members, a super_junior
/// can edit anyone) — the app previously had Add and Renew but no way to
/// fix a typo'd name or an outdated phone number at all.
///
/// Gender is intentionally not editable here — see [MemberService.updateMember].
class EditMemberScreen extends StatefulWidget {
  final Member member;
  final MemberService memberService;
  final DataRefreshBus dataBus;

  const EditMemberScreen({
    super.key,
    required this.member,
    required this.memberService,
    required this.dataBus,
  });

  @override
  State<EditMemberScreen> createState() => _EditMemberScreenState();
}

class _EditMemberScreenState extends State<EditMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.member.fullName);
  late final _phoneController = TextEditingController(text: widget.member.whatsAppNumber);
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final strings = AppStrings.of(context);
    setState(() => _saving = true);
    try {
      final updated = await widget.memberService.updateMember(
        memberId: widget.member.id,
        fullName: _nameController.text.trim(),
        whatsAppNumber: PhoneNumber.normalize(_phoneController.text),
      );
      // Before the `mounted` check: the change is saved even if the person
      // left the screen meanwhile, so the lists must still refresh.
      widget.dataBus.bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.changesSavedSuccess),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(updated);
    } catch (error, stack) {
      debugPrint('Edit member failed: $error\n$stack');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.saveChangesError),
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
      canPop: !_saving,
      child: Scaffold(
      appBar: AppBar(title: Text(strings.editMemberTitle)),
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
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(label: strings.saveChangesButton, onPressed: _save, loading: _saving),
            ],
          ),
        ),
      ),
    ));
  }
}


