import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/primary_button.dart';
import '../../l10n/app_strings.dart';
import '../../services/auth_service.dart';

/// No self-signup screen exists on purpose: every account - Super Junior or
/// Junior - is provisioned in Supabase by an existing Super Junior, never
/// chosen by the person signing in. This screen only signs in against an
/// already-provisioned account.
class LoginScreen extends StatefulWidget {
  final AuthService authService;
  final void Function(AppSession session) onSignedIn;

  const LoginScreen({super.key, required this.authService, required this.onSignedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _loading = false;
  String? _error;
  bool _obscure = true;

  Future<void> _signIn() async {
    // The keyboard's "done" key calls this directly, bypassing the button's
    // own loading guard - without this a held/repeated Enter fired several
    // sign-ins at once.
    if (_loading) return;

    final strings = AppStrings.of(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = strings.incorrectCredentialsError);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    String? error;
    AppSession? session;
    try {
      session = await widget.authService.signIn(email: email, password: password);
    } on AccountDisabledException {
      error = strings.accountDisabledError;
    } on AccountNotProvisionedException {
      error = strings.accountNotProvisionedError;
    } on SignInException catch (e) {
      switch (e.failure) {
        case SignInFailure.invalidCredentials:
          error = strings.incorrectCredentialsError;
        case SignInFailure.network:
          error = strings.signInNetworkError;
        case SignInFailure.rateLimited:
          error = strings.signInRateLimitedError;
      }
    } catch (error_, stack) {
      // Never surface raw Supabase/auth errors to the person; log them.
      debugPrint('Sign-in failed unexpectedly: $error_\n$stack');
      error = strings.signInNetworkError;
    }

    // The auth listener or a session restore may have replaced this screen
    // while the request was in flight.
    if (!mounted) return;
    if (session != null) {
      widget.onSignedIn(session);
      return;
    }
    setState(() {
      _error = error;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AutofillGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/branding/junior_gym_logo.png',
                    height: 140,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(strings.signInTitle, style: AppTypography.headline()),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username, AutofillHints.email],
                    autocorrect: false,
                    enableSuggestions: false,
                    onSubmitted: (_) => _passwordFocus.requestFocus(),
                    decoration: InputDecoration(labelText: strings.emailLabel),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _passwordController,
                    focusNode: _passwordFocus,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    autocorrect: false,
                    enableSuggestions: false,
                    onSubmitted: (_) => _signIn(),
                    decoration: InputDecoration(
                      labelText: strings.passwordLabel,
                      suffixIcon: IconButton(
                        tooltip: _obscure ? strings.showPasswordTooltip : strings.hidePasswordTooltip,
                        icon: Icon(
                          _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(_error!, style: AppTypography.body(color: AppColors.brandRedText)),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(label: strings.signInButton, onPressed: _signIn, loading: _loading),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
