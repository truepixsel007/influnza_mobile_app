import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PredictiveBackEvent;

/// The one page transition the app uses on iOS and Android alike.
///
/// A new page slides in from the right while the page under it drifts a
/// little to the left and dims, as on iOS. Going back plays it in reverse,
/// and both back gestures follow the finger the whole way:
///
///  * a swipe from the left edge, on both platforms;
///  * Android's system back gesture (predictive back, Android 14 and later),
///    which the page tracks instead of popping only once the swipe ends.
///
/// The back button and Android's back key play the same animation.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  static const _slide = CupertinoPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 360);

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _slide.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final page = _slide.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
    return defaultTargetPlatform == TargetPlatform.android
        ? _SystemBackGesture(route: route, child: page)
        : page;
  }
}

/// Every platform gets [AppPageTransitionsBuilder], so the app feels the same
/// on each. Set as the theme's `pageTransitionsTheme`.
const appPageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: AppPageTransitionsBuilder(),
    TargetPlatform.iOS: AppPageTransitionsBuilder(),
    TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
    TargetPlatform.linux: AppPageTransitionsBuilder(),
    TargetPlatform.macOS: AppPageTransitionsBuilder(),
    TargetPlatform.windows: AppPageTransitionsBuilder(),
  },
);

/// Lets Android's predictive back gesture drag the current page, so the page
/// behind shows while the finger moves, as the edge swipe does.
class _SystemBackGesture extends StatefulWidget {
  const _SystemBackGesture({required this.route, required this.child});

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<_SystemBackGesture> createState() => _SystemBackGestureState();
}

class _SystemBackGestureState extends State<_SystemBackGesture>
    with WidgetsBindingObserver {
  PageRoute<dynamic> get _route => widget.route;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Only the top page answers, and only while it may be popped: a page that
  // blocks back (a PopScope) gets the ordinary back event instead.
  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent ||
        !_route.isCurrent ||
        !_route.popGestureEnabled) {
      return false;
    }
    _route.handleStartBackGesture(progress: 1 - backEvent.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) =>
      _route.handleUpdateBackGestureProgress(progress: 1 - backEvent.progress);

  @override
  void handleCancelBackGesture() => _route.handleCancelBackGesture();

  @override
  void handleCommitBackGesture() => _route.handleCommitBackGesture();

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Used where one stage of the app replaces another (splash, onboarding,
/// sign-in, home), so there is nothing to go back to. The new stage fades
/// in while growing from just under full size.
Route<T> fadeThroughRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 380),
  reverseTransitionDuration: const Duration(milliseconds: 280),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, animation, _, child) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween(begin: 0.96, end: 1.0).animate(curved),
        child: child,
      ),
    );
  },
);

extension AppNavigation on BuildContext {
  /// Opens [page] on top, with the app's slide and its back gestures.
  Future<T?> push<T>(Widget page) =>
      Navigator.of(this).push<T>(MaterialPageRoute(builder: (_) => page));

  /// Opens a task page, such as a form with a close button, that rises from
  /// the bottom. It closes with its button or the system back, not a swipe,
  /// so a half-filled form is not lost by accident.
  Future<T?> pushModal<T>(Widget page) => Navigator.of(
    this,
  ).push<T>(MaterialPageRoute(builder: (_) => page, fullscreenDialog: true));

  void replaceWith(Widget page) =>
      Navigator.of(this).pushReplacement<void, void>(fadeThroughRoute(page));

  void resetTo(Widget page) => Navigator.of(
    this,
  ).pushAndRemoveUntil<void>(fadeThroughRoute(page), (_) => false);

  void showMessage(String message) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
