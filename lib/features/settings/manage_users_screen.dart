import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/password_generator.dart';
import '../../core/widgets/directory_view.dart' show LoadErrorState;
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../l10n/app_strings.dart';
import '../../models/authorization.dart';
import '../../models/managed_user.dart';
import '../../services/user_management_service.dart';

/// Only ever pushed from Settings when [Authorization.canManageUsers] is
/// true (§33) — but that's a UI convenience, not the security boundary.
/// If a junior somehow reached this screen, [UserManagementService.listUsers]
/// would come back empty (the `list_profiles()` function itself refuses to
/// return rows to anyone but a super_junior), and any role/disable update
/// would be rejected by `profiles_update_super_junior_only` RLS. This
/// screen never assumes the person in front of it is allowed to be here —
/// the backend re-checks every single action.
class ManageUsersScreen extends StatefulWidget {
  final UserManagementService userManagementService;
  final String currentUserId;
  final VoidCallback onLogout;

  const ManageUsersScreen({
    super.key,
    required this.userManagementService,
    required this.currentUserId,
    required this.onLogout,
  });

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  late Future<List<ManagedUser>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.userManagementService.listUsers();
  }

  void _refresh() => setState(() => _future = widget.userManagementService.listUsers());

  Future<void> _openAddUser() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddUserSheet(userManagementService: widget.userManagementService),
    );
    if (created == true && mounted) _refresh();
  }

  Future<void> _changeRole(ManagedUser user, AppRole newRole) async {
    final strings = AppStrings.of(context);
    final isSelfDemotion = user.id == widget.currentUserId && newRole == AppRole.junior;
    if (isSelfDemotion) {
      // Stop a super_junior from locking themselves out by accident —
      // not a security control (the backend would allow it), just a
      // sensible UX guard against an unrecoverable mistake.
      final confirmed = await _confirm(
        strings.removeOwnAccessTitle,
        strings.removeOwnAccessMessage,
      );
      if (confirmed != true) return;
    }
    try {
      await widget.userManagementService.setRole(user.id, newRole);
    } on LastSuperJuniorException {
      _showWarning(strings.lastSuperJuniorError);
      return;
    } catch (error, stack) {
      debugPrint('Change role failed: $error\n$stack');
      _showError(strings.saveChangesError);
      return;
    }
    // The message above promises an immediate sign-out for a reason: the
    // Authorization object held by the running app was fixed at login and
    // does not hot-update (see AUDIT2.md's documented limitation) — the
    // Men tab and this very screen would otherwise keep rendering as if
    // nothing changed, even though every RLS-backed query underneath
    // would suddenly start returning empty for the demoted account. A
    // real re-login is the only way to get a session that actually
    // matches the new role.
    if (isSelfDemotion) {
      widget.onLogout();
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(strings.roleUpdatedSuccess),
        backgroundColor: AppColors.statusActive,
        behavior: SnackBarBehavior.floating,
      ),
    );
    _refresh();
  }

  Future<void> _toggleDisabled(ManagedUser user) async {
    final strings = AppStrings.of(context);
    final isSelfDisable = user.id == widget.currentUserId && !user.disabled;
    if (isSelfDisable) {
      final confirmed = await _confirm(
        strings.disableOwnAccountTitle,
        strings.disableOwnAccountMessage,
      );
      if (confirmed != true) return;
    }
    final wasDisabled = user.disabled;
    try {
      await widget.userManagementService.setDisabled(user.id, !user.disabled);
    } on LastSuperJuniorException {
      _showWarning(strings.lastSuperJuniorError);
      return;
    } catch (error, stack) {
      debugPrint('Toggle disabled failed: $error\n$stack');
      _showError(strings.saveChangesError);
      return;
    }
    if (isSelfDisable) {
      widget.onLogout();
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(wasDisabled ? strings.accountEnabledSuccess : strings.accountDisabledSuccess),
        backgroundColor: AppColors.statusActive,
        behavior: SnackBarBehavior.floating,
      ),
    );
    _refresh();
  }

  void _showWarning(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.statusExpiringSoon,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.statusExpired,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.statusActive,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _changeEmail(ManagedUser user) async {
    final strings = AppStrings.of(context);
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _ChangeEmailDialog(
        currentEmail: user.email,
        onSave: (email) =>
            widget.userManagementService.updateEmail(userId: user.id, email: email),
      ),
    );
    if (changed != true || !mounted) return;
    _showSuccess(strings.emailChangedSuccess);
    _refresh();
  }

  Future<void> _setPassword(ManagedUser user) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SetPasswordDialog(
        accountLabel: '${user.fullName} (${user.email})',
        onSave: (password) =>
            widget.userManagementService.setPassword(userId: user.id, password: password),
      ),
    );
  }

  Future<void> _deleteAccount(ManagedUser user) async {
    final strings = AppStrings.of(context);
    final deleted = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteAccountDialog(
        user: user,
        onDelete: () => widget.userManagementService.deleteUser(user.id),
      ),
    );
    if (deleted != true || !mounted) return;
    _showSuccess(strings.accountDeletedSuccess);
    _refresh();
  }

  Future<bool?> _confirm(String title, String message) {
    final strings = AppStrings.of(context);
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.confirm, style: const TextStyle(color: AppColors.brandRedText)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.manageUsersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddUser,
        backgroundColor: AppColors.brandRed,
        icon: const Icon(Icons.person_add_rounded),
        label: Text(strings.addUserButton),
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<ManagedUser>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              debugPrint('Loading users failed: ${snapshot.error}');
              return LoadErrorState(onRetry: () async => _refresh());
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator(color: AppColors.brandRed));
            }
            final users = snapshot.data!;
            if (users.isEmpty) {
              return EmptyState(
                icon: Icons.people_outline_rounded,
                title: strings.noUsersTitle,
                message: strings.noUsersMessage,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.md,
                  AppSpacing.screenPadding, 100),
              itemCount: users.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) => _UserTile(
                user: users[i],
                isSelf: users[i].id == widget.currentUserId,
                onChangeRole: (role) => _changeRole(users[i], role),
                onToggleDisabled: () => _toggleDisabled(users[i]),
                onChangeEmail: () => _changeEmail(users[i]),
                onSetPassword: () => _setPassword(users[i]),
                // Deleting your own account from here is refused by the
                // server as well; hiding it just avoids offering a dead end.
                onDelete: users[i].id == widget.currentUserId
                    ? null
                    : () => _deleteAccount(users[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final ManagedUser user;
  final bool isSelf;
  final ValueChanged<AppRole> onChangeRole;
  final VoidCallback onToggleDisabled;
  final VoidCallback onChangeEmail;
  final VoidCallback onSetPassword;
  final VoidCallback? onDelete; // null = not offered (your own account)

  const _UserTile({
    required this.user,
    required this.isSelf,
    required this.onChangeRole,
    required this.onToggleDisabled,
    required this.onChangeEmail,
    required this.onSetPassword,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Container(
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(user.fullName,
                              style: AppTypography.bodyStrong(), overflow: TextOverflow.ellipsis),
                        ),
                        if (isSelf) ...[
                          const SizedBox(width: 6),
                          Text(strings.youSuffix, style: AppTypography.caption()),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(user.email, style: AppTypography.body()),
                  ],
                ),
              ),
              if (user.disabled)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.statusExpiredDim,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(strings.disabledBadge,
                      style: AppTypography.caption(color: AppColors.brandRedText)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<AppRole>(
                  segments: [
                    ButtonSegment(value: AppRole.junior, label: Text(strings.roleJunior)),
                    ButtonSegment(value: AppRole.superJunior, label: Text(strings.roleSuperJunior)),
                  ],
                  selected: {user.role},
                  onSelectionChanged: (s) => onChangeRole(s.first),
                  style: SegmentedButton.styleFrom(
                    backgroundColor: AppColors.surfaceElevated,
                    selectedBackgroundColor: AppColors.brandRed,
                    selectedForegroundColor: Colors.white,
                    foregroundColor: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                onPressed: onToggleDisabled,
                icon: Icon(
                  user.disabled ? Icons.lock_open_rounded : Icons.lock_rounded,
                  color: user.disabled ? AppColors.statusActive : AppColors.statusExpired,
                ),
                tooltip: user.disabled ? strings.reEnableTooltip : strings.disableTooltip,
              ),
              PopupMenuButton<_UserMenuAction>(
                tooltip: strings.accountActionsTooltip,
                color: AppColors.surfaceElevated,
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary),
                onSelected: (action) {
                  switch (action) {
                    case _UserMenuAction.changeEmail:
                      onChangeEmail();
                    case _UserMenuAction.setPassword:
                      onSetPassword();
                    case _UserMenuAction.delete:
                      onDelete?.call();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _UserMenuAction.changeEmail,
                    child: Text(strings.changeEmailAction),
                  ),
                  PopupMenuItem(
                    value: _UserMenuAction.setPassword,
                    child: Text(strings.setPasswordAction),
                  ),
                  if (onDelete != null)
                    PopupMenuItem(
                      value: _UserMenuAction.delete,
                      child: Text(
                        strings.deleteAccountAction,
                        style: const TextStyle(color: AppColors.brandRedText),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddUserSheet extends StatefulWidget {
  final UserManagementService userManagementService;
  const _AddUserSheet({required this.userManagementService});

  @override
  State<_AddUserSheet> createState() => _AddUserSheetState();
}

class _AddUserSheetState extends State<_AddUserSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  AppRole _role = AppRole.junior;
  bool _saving = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return; // a double tap must not create the account twice
    if (!_formKey.currentState!.validate()) return;
    final strings = AppStrings.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.userManagementService.createUser(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        fullName: _nameController.text.trim(),
        role: _role,
      );
      if (mounted) Navigator.pop(context, true);
    } on UserManagementException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message; // already a clean, UI-safe message
      });
    } catch (error, stack) {
      debugPrint('Create user failed: $error\n$stack');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = strings.saveMemberError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xl),
        decoration: const BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
        child: Form(
          key: _formKey,
          // Scrollable so the keyboard can't overflow the sheet on small screens.
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.addUserSheetTitle, style: AppTypography.headline()),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(100)],
                decoration: InputDecoration(labelText: strings.fullNameLabel),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? strings.fullNameValidator : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(labelText: strings.emailLabel),
                validator: (v) =>
                    (v == null || !_emailPattern.hasMatch(v.trim())) ? strings.emailValidator : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: strings.temporaryPasswordLabel,
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: strings.generatePasswordTooltip,
                        icon: const Icon(Icons.autorenew_rounded, size: 20),
                        onPressed: () => setState(() {
                          _passwordController.text = generatePassword();
                          _obscurePassword = false; // so it can be read out / copied
                        }),
                      ),
                      IconButton(
                        tooltip: _obscurePassword
                            ? strings.showPasswordTooltip
                            : strings.hidePasswordTooltip,
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ],
                  ),
                ),
                validator: (v) =>
                    (v == null || v.length < 8) ? strings.passwordValidator : null,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(strings.roleLabel, style: AppTypography.caption()),
              const SizedBox(height: AppSpacing.xs),
              SegmentedButton<AppRole>(
                segments: [
                  ButtonSegment(value: AppRole.junior, label: Text(strings.roleJunior)),
                  ButtonSegment(value: AppRole.superJunior, label: Text(strings.roleSuperJunior)),
                ],
                selected: {_role},
                onSelectionChanged: (s) => setState(() => _role = s.first),
                style: SegmentedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  selectedBackgroundColor: AppColors.brandRed,
                  selectedForegroundColor: Colors.white,
                  foregroundColor: AppColors.textSecondary,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(_error!, style: AppTypography.body(color: AppColors.brandRedText)),
              ],
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(label: strings.createAccountButton, onPressed: _submit, loading: _saving),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

enum _UserMenuAction { changeEmail, setPassword, delete }

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Edits a login's email. Errors from the server (e.g. "already registered")
/// are shown inside the dialog so the person can correct and retry.
class _ChangeEmailDialog extends StatefulWidget {
  final String currentEmail;
  final Future<void> Function(String email) onSave;

  const _ChangeEmailDialog({required this.currentEmail, required this.onSave});

  @override
  State<_ChangeEmailDialog> createState() => _ChangeEmailDialogState();
}

class _ChangeEmailDialogState extends State<_ChangeEmailDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.currentEmail);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final strings = AppStrings.of(context);
    final email = _controller.text.trim();
    if (!_emailPattern.hasMatch(email)) {
      setState(() => _error = strings.emailValidator);
      return;
    }
    if (email.toLowerCase() == widget.currentEmail.toLowerCase()) {
      Navigator.pop(context, false); // nothing to change
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(email);
      if (mounted) Navigator.pop(context, true);
    } on UserManagementException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    } catch (error, stack) {
      debugPrint('Account action failed: $error\n$stack');
      if (mounted) {
        setState(() {
          _saving = false;
          _error = strings.saveChangesError;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      title: Text(strings.changeEmailAction),
      content: TextField(
        controller: _controller,
        autofocus: true,
        enabled: !_saving,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        enableSuggestions: false,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(labelText: strings.newEmailLabel, errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(strings.cancel),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandRed),
                )
              : Text(strings.saveChangesButton),
        ),
      ],
    );
  }
}

/// Sets a new password for an account. A Super Junior can never READ an
/// existing password (only a hash is stored), so this generates a strong one
/// - editable - and shows it, with a copy button, both before and right
/// after saving so it can be handed to the employee.
class _SetPasswordDialog extends StatefulWidget {
  final String accountLabel;
  final Future<void> Function(String password) onSave;

  const _SetPasswordDialog({required this.accountLabel, required this.onSave});

  @override
  State<_SetPasswordDialog> createState() => _SetPasswordDialogState();
}

class _SetPasswordDialogState extends State<_SetPasswordDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: generatePassword());
  bool _saving = false;
  bool _saved = false;
  bool _copied = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _controller.text));
    if (!mounted) return;
    setState(() => _copied = true);
  }

  Future<void> _save() async {
    if (_saving) return;
    final strings = AppStrings.of(context);
    final password = _controller.text;
    if (password.length < 8) {
      setState(() => _error = strings.passwordValidator);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(password);
      if (mounted) {
        setState(() {
          _saving = false;
          _saved = true;
        });
      }
    } on UserManagementException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    } catch (error, stack) {
      debugPrint('Account action failed: $error\n$stack');
      if (mounted) {
        setState(() {
          _saving = false;
          _error = strings.saveChangesError;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      title: Text(_saved ? strings.passwordUpdatedTitle : strings.setPasswordAction),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.accountLabel, style: AppTypography.caption()),
          const SizedBox(height: AppSpacing.sm),
          if (_saved) ...[
            Text(strings.passwordUpdatedMessage, style: AppTypography.body()),
            const SizedBox(height: AppSpacing.sm),
          ],
          TextField(
            controller: _controller,
            readOnly: _saved,
            enabled: !_saving,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() => _copied = false),
            decoration: InputDecoration(
              labelText: strings.newPasswordLabel,
              errorText: _error,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_saved)
                    IconButton(
                      tooltip: strings.generatePasswordTooltip,
                      icon: const Icon(Icons.autorenew_rounded, size: 20),
                      onPressed: _saving
                          ? null
                          : () => setState(() {
                                _controller.text = generatePassword();
                                _copied = false;
                              }),
                    ),
                  IconButton(
                    tooltip: strings.copyTooltip,
                    icon: Icon(
                      _copied ? Icons.check_rounded : Icons.copy_rounded,
                      size: 20,
                      color: _copied ? AppColors.statusActive : null,
                    ),
                    onPressed: _copy,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: _saved
          ? [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(strings.doneButton),
              ),
            ]
          : [
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: Text(strings.cancel),
              ),
              TextButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.brandRed),
                      )
                    : Text(strings.saveChangesButton),
              ),
            ],
    );
  }
}

/// Permanent deletion needs the account's email typed back: it can't be
/// undone, so a stray tap must not be enough.
class _DeleteAccountDialog extends StatefulWidget {
  final ManagedUser user;
  final Future<void> Function() onDelete;

  const _DeleteAccountDialog({required this.user, required this.onDelete});

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _deleting = false;
  String? _error;

  bool get _confirmed =>
      _controller.text.trim().toLowerCase() == widget.user.email.trim().toLowerCase();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_deleting || !_confirmed) return;
    final strings = AppStrings.of(context);
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await widget.onDelete();
      if (mounted) Navigator.pop(context, true);
    } on LastSuperJuniorException {
      if (mounted) {
        setState(() {
          _deleting = false;
          _error = strings.lastSuperJuniorError;
        });
      }
    } on UserManagementException catch (e) {
      if (mounted) {
        setState(() {
          _deleting = false;
          _error = e.message;
        });
      }
    } catch (error, stack) {
      debugPrint('Account action failed: $error\n$stack');
      if (mounted) {
        setState(() {
          _deleting = false;
          _error = strings.saveChangesError;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      title: Text(strings.deleteAccountTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.deleteAccountMessage(widget.user.fullName, widget.user.email)),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _controller,
            enabled: !_deleting,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: strings.deleteAccountConfirmLabel,
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.pop(context, false),
          child: Text(strings.cancel),
        ),
        TextButton(
          onPressed: (_confirmed && !_deleting) ? _delete : null,
          child: _deleting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.statusExpired),
                )
              : Text(
                  strings.deleteAccountButton,
                  style: TextStyle(color: _confirmed ? AppColors.statusExpired : null),
                ),
        ),
      ],
    );
  }
}
