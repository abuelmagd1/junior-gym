import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_shell.dart';
import 'core/config/app_config.dart';
import 'core/storage/secure_session_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/data_refresh_bus.dart';
import 'core/utils/settings_store.dart';
import 'core/utils/subscription_calculator.dart';
import 'features/auth/login_screen.dart';
import 'l10n/app_strings.dart';
import 'l10n/app_strings_delegate.dart';
import 'l10n/locale_controller.dart';
import 'services/auth_service.dart';
import 'services/member_service.dart';
import 'services/supabase_member_service.dart';
import 'services/user_management_service.dart';
import 'services/whatsapp_service.dart';

/// Single funnel for errors nobody caught. Swap the body for a crash
/// reporter (Sentry, Crashlytics) later without touching any call site.
void _reportError(Object error, StackTrace? stack) {
  debugPrint('Unhandled error: $error\n${stack ?? ''}');
}

void _installGlobalErrorHandlers() {
  // Errors thrown while building/laying out/painting widgets.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _reportError(details.exception, details.stack);
  };
  // Async errors that escape every try/catch (a forgotten `await` in a
  // button handler used to vanish without a trace).
  PlatformDispatcher.instance.onError = (error, stack) {
    _reportError(error, stack);
    return true;
  };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installGlobalErrorHandlers();

  try {
    AppConfig.validate();
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
      authOptions: FlutterAuthClientOptions(
        // The login session lives in the Android Keystore / iOS Keychain,
        // not in readable SharedPreferences. An existing login is migrated.
        localStorage: SecureSessionStorage(
          store: FlutterSecureKeyValueStore(),
          legacyPreferencesKey: AppConfig.legacySessionKey,
        ),
        // Sign-in is email + password only: nothing should ever be able to
        // start a session from an incoming link (deep-link abuse).
        detectSessionInUri: false,
      ),
    );
  } catch (error, stack) {
    _reportError(error, stack);
    runApp(const _StartupFailureApp());
    return;
  }

  final localeController = LocaleController();
  await localeController.load(); // never throws; read before first paint
  final thresholdDays = await SettingsStore.loadThresholdDays(); // never throws
  runApp(JuniorGymApp(
    localeController: localeController,
    expiringSoonThresholdDays: thresholdDays,
  ));
}

class JuniorGymApp extends StatefulWidget {
  final LocaleController localeController;

  /// The saved "expiring soon" window (Settings), read before the first frame.
  final int expiringSoonThresholdDays;

  const JuniorGymApp({
    super.key,
    required this.localeController,
    this.expiringSoonThresholdDays = SettingsStore.defaultThresholdDays,
  });

  @override
  State<JuniorGymApp> createState() => _JuniorGymAppState();
}

class _JuniorGymAppState extends State<JuniorGymApp> with WidgetsBindingObserver {
  late final AuthService _authService = AuthService(Supabase.instance.client);
  late final MemberService _memberService =
      SupabaseMemberService(Supabase.instance.client);
  late final UserManagementService _userManagementService =
      UserManagementService(Supabase.instance.client);
  final WhatsAppService _whatsAppService = UrlLauncherWhatsAppService();
  late final SubscriptionCalculator _calculator = SubscriptionCalculator(
      expiringSoonThresholdDays: widget.expiringSoonThresholdDays);
  final DataRefreshBus _dataBus = DataRefreshBus();

  // Built once. `AppTheme.dark` constructs a new ThemeData (and font
  // objects) on every read, and MaterialApp re-themes the whole tree
  // whenever the ThemeData it is handed is not identical to the last one.
  late final ThemeData _theme = AppTheme.dark;

  /// How often coming back to the foreground re-checks the account. Returning
  /// from WhatsApp fires a resume every time; one small query per minute is
  /// plenty to notice a disabled account or a changed role.
  static const Duration _revalidateEvery = Duration(minutes: 1);

  AppSession? _session;
  bool _checkingSession = true;
  bool _sessionCheckFailed = false;
  bool _revalidating = false;
  DateTime? _lastValidation;
  StreamSubscription<void>? _signedOutSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Token lifecycle: if the server ends the session (revoked, refresh
    // token rejected) go back to the login screen instead of leaving an
    // "authenticated" UI whose every query silently returns nothing.
    _signedOutSub = _authService.onSignedOut.listen((_) {
      if (mounted && _session != null) setState(() => _session = null);
    });
    _restoreSession();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _signedOutSub?.cancel();
    _dataBus.dispose();
    _calculator.dispose();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    try {
      final session = await _authService.currentSession();
      if (!mounted) return;
      setState(() {
        _session = session;
        _checkingSession = false;
        _sessionCheckFailed = false;
        _lastValidation = DateTime.now();
      });
    } catch (error, stack) {
      _reportError(error, stack);
      if (!mounted) return;
      setState(() {
        _session = null;
        _checkingSession = false;
        // A stored login plus an error means the SERVER couldn't be reached.
        // Sending the person to the login form would be wrong (their login
        // is fine); offer a retry instead.
        _sessionCheckFailed = _authService.hasStoredSession;
      });
    }
  }

  void _retrySessionCheck() {
    setState(() {
      _checkingSession = true;
      _sessionCheckFailed = false;
    });
    _restoreSession();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _revalidateSession();
  }

  /// Role and `disabled` are re-read from the database, so an admin's change
  /// (disable an account, change a role) takes effect when the app returns
  /// to the foreground instead of only at the next login.
  Future<void> _revalidateSession() async {
    final current = _session;
    if (current == null || _revalidating) return;
    final last = _lastValidation;
    if (last != null && DateTime.now().difference(last) < _revalidateEvery) return;

    _revalidating = true;
    try {
      final fresh = await _authService.currentSession();
      _lastValidation = DateTime.now();
      if (!mounted) return;
      if (fresh == null) {
        setState(() => _session = null); // disabled / removed: back to login
      } else if (fresh.role != current.role || fresh.userId != current.userId) {
        setState(() => _session = fresh); // shell is keyed on the role
      }
    } catch (_) {
      // Offline or a transient backend error: keep the current session.
    } finally {
      _revalidating = false;
    }
  }

  Future<void> _logout() async {
    try {
      await _authService.signOut();
    } catch (error, stack) {
      // Offline sign-out must still take the person out of the app.
      _reportError(error, stack);
    }
    // Replacing the whole subtree (the `_session == null` branch below) is
    // what guarantees no widget state, Future, or controller from the
    // previous account survives into the next login.
    if (mounted) {
      setState(() => _session = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.localeController,
      builder: (context, _) => MaterialApp(
        title: 'Junior Gym',
        debugShowCheckedModeBanner: false,
        theme: _theme,
        darkTheme: _theme,
        themeMode: ThemeMode.dark,
        locale: widget.localeController.locale,
        supportedLocales: AppStringsDelegate.supportedLocales,
        localizationsDelegates: const [
          AppStringsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: _checkingSession
            ? const _SplashLoader()
            : _sessionCheckFailed
                ? _SessionCheckFailed(onRetry: _retrySessionCheck)
                : _session == null
                    ? LoginScreen(
                        authService: _authService,
                        onSignedIn: (session) => setState(() {
                          _session = session;
                          _lastValidation = DateTime.now();
                        }),
                      )
                    : AppShell(
                        // Keyed to the user AND role: a new login, or a role
                        // change noticed on resume, tears the whole tab tree
                        // down and rebuilds every screen fresh - no stale
                        // data or tabs from a prior role.
                        key: ValueKey('${_session!.userId}:${_session!.role.name}'),
                        memberService: _memberService,
                        whatsAppService: _whatsAppService,
                        calculator: _calculator,
                        dataBus: _dataBus,
                        authorization: _session!.authorization,
                        userManagementService: _userManagementService,
                        currentUserId: _session!.userId,
                        localeController: widget.localeController,
                        onLogout: _logout,
                      ),
      ),
    );
  }
}

class _SplashLoader extends StatelessWidget {
  const _SplashLoader();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// Shown when a stored login exists but the server couldn't be reached at
/// launch. Retrying is the right action; asking for the password again
/// would not be.
class _SessionCheckFailed extends StatelessWidget {
  final VoidCallback onRetry;
  const _SessionCheckFailed({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 48),
                const SizedBox(height: 16),
                Text(
                  strings.serverUnreachableMessage,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: onRetry, child: Text(strings.retryButton)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Last-resort screen when the app can't even start (bad configuration,
/// Supabase failed to initialize). It runs BEFORE localization exists, so
/// it shows both languages.
class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded, size: 48),
                  SizedBox(height: 16),
                  Text(
                    'مقدرناش نشغّل التطبيق. اقفله وافتحه تاني، ولو المشكلة فضلت كلّم المسؤول.',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                  ),
                  SizedBox(height: 12),
                  Text(
                    "The app couldn't start. Close and reopen it; if it keeps happening, contact your administrator.",
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
