import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_scope.dart';
import 'core/constants/app_assets.dart';
import 'core/navigation/app_navigation.dart';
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

  @override
  void initState() {
    super.initState();
    _dependencies.session.addListener(_onSessionChanged);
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
    child: MaterialApp(
      title: AppStrings.brand,
      navigatorKey: _navigator,
      scaffoldMessengerKey: _messenger,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.overlayStyle,
        // Follows the user's text size up to the point where cards still fit.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.35,
          child: child!,
        ),
      ),
      home: const SplashScreen(),
    ),
  );
}
