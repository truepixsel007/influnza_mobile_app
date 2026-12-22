import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_scope.dart';
import 'core/constants/app_assets.dart';
import 'core/navigation/app_navigation.dart';
import 'core/network/api_logger.dart';
import 'core/network/screen_tracker.dart';
import 'core/theme/app_theme.dart';
import 'models/user_role.dart';
import 'views/auth/phone_login_screen.dart';
import 'views/splash/splash_screen.dart';

class InflunzaApp extends StatefulWidget {
  const InflunzaApp({super.key, this.dependencies});

  /// Overrides the default services, for tests.
  final AppDependencies? dependencies;

  @override
  State<InflunzaApp> createState() => _InflunzaAppState();
}

class _InflunzaAppState extends State<InflunzaApp> {
  late final _dependencies = widget.dependencies ?? AppDependencies();
  final _navigator = GlobalKey<NavigatorState>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  /// Lets the debug log name the screen each API call was made on.
  final _observers = <NavigatorObserver>[
    if (kDebugMode) ScreenObserver(ApiLogger.screens, home: '$SplashScreen'),
  ];

  @override
  void initState() {
    super.initState();
    _dependencies.session.addListener(_onSessionChanged);
    // Done long before the splash screen, which is always light, closes.
    _dependencies.theme.load();
  }

  /// When the API ends the session, goes back to sign-in from wherever the
  /// user is.
  void _onSessionChanged() {
    final session = _dependencies.session;
    final navigator = _navigator.currentState;
    if (!session.hasExpired || navigator == null) return;
    navigator.pushAndRemoveUntil<void>(
      fadeThroughRoute(
        PhoneLoginScreen(initialRole: session.role ?? UserRole.creator),
      ),
      (_) => false,
    );
    _messenger.currentState?.showSnackBar(
      const SnackBar(content: Text('Your session ended. Sign in again.')),
    );
  }

  @override
  void dispose() {
    _dependencies.session.removeListener(_onSessionChanged);
    if (widget.dependencies == null) _dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    dependencies: _dependencies,
    child: ListenableBuilder(
      listenable: _dependencies.theme,
      builder: (context, _) => MaterialApp(
        title: AppStrings.brand,
        navigatorKey: _navigator,
        scaffoldMessengerKey: _messenger,
        navigatorObservers: _observers,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _dependencies.theme.mode,
        themeAnimationDuration: AppTheme.switchDuration,
        themeAnimationCurve: Curves.easeInOut,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayFor(Theme.of(context).brightness),
          // Follows the user's text size up to the point where cards still fit.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.35,
            child: child!,
          ),
        ),
        home: const SplashScreen(),
      ),
    ),
  );
}
