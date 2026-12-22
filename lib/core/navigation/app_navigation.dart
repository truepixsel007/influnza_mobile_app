import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsBinding;
import 'package:flutter/services.dart' show PredictiveBackEvent;

import '../network/screen_tracker.dart';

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
    final android = defaultTargetPlatform == TargetPlatform.android;
    final page = _slide.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      android
          ? PageSnapshot(
              route: route,
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              child: child,
            )
          : child,
    );
    return android ? _SystemBackGesture(route: route, child: page) : page;
  }
}

/// Moves a picture of the page while it slides, in place of the page itself.
///
/// The glass, shadows and lights of a page take a mid-range Android phone
/// 50 to 100 ms to draw, and a slide draws two pages for every frame. A
/// picture of each takes next to nothing. The page is live again as soon as
/// it rests, and taps reach it all along.
class PageSnapshot extends StatefulWidget {
  const PageSnapshot({
    super.key,
    required this.route,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final PageRoute<dynamic> route;
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  /// Whether the page around [context] is still on its way in as a picture,
  /// so that nothing inside it can be seen to move.
  static bool isOpening(BuildContext context) =>
      context.findAncestorStateOfType<_PageSnapshotState>()?._opening ?? false;

  @override
  State<PageSnapshot> createState() => _PageSnapshotState();
}

class _PageSnapshotState extends State<PageSnapshot> {
  final _picture = SnapshotController();
  late bool _opening = widget.route.offstage || !widget.animation.isCompleted;

  @override
  void initState() {
    super.initState();
    _listen(widget);
    _update();
  }

  @override
  void didUpdateWidget(PageSnapshot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation == widget.animation &&
        oldWidget.secondaryAnimation == widget.secondaryAnimation) {
      return;
    }
    _ignore(oldWidget);
    _listen(widget);
    _update();
  }

  @override
  void dispose() {
    _ignore(widget);
    _picture.dispose();
    super.dispose();
  }

  void _listen(PageSnapshot widget) {
    widget.animation.addListener(_update);
    widget.secondaryAnimation.addListener(_update);
  }

  void _ignore(PageSnapshot widget) {
    widget.animation.removeListener(_update);
    widget.secondaryAnimation.removeListener(_update);
  }

  static bool _isPartWay(Animation<double> animation) =>
      animation.value > 0 && animation.value < 1;

  void _update() {
    // At rest and in the first frame, where heroes are measured, the page is
    // drawn as usual. By the second frame the heroes have left it.
    _picture.allowSnapshotting =
        !widget.route.offstage &&
        (_isPartWay(widget.animation) || _isPartWay(widget.secondaryAnimation));
    if (!widget.route.offstage && widget.animation.isCompleted) {
      _opening = false;
    }
  }

  /// Sharp enough in motion, and half the work of a full picture on a phone
  /// with three pixels to the point.
  static const _maxPixelRatio = 2.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // The picture takes its sharpness from the MediaQuery. The page keeps
    // its own.
    return MediaQuery(
      data: media.copyWith(
        devicePixelRatio: math.min(media.devicePixelRatio, _maxPixelRatio),
      ),
      child: SnapshotWidget(
        controller: _picture,
        // A page with a native view inside cannot be pictured, and slides live.
        mode: SnapshotMode.permissive,
        autoresize: true,
        child: MediaQuery(data: media, child: widget.child),
      ),
    );
  }
}

/// A [MaterialPageRoute] that is smooth on Android: the slide waits for the
/// pictures of [PageSnapshot], and a back gesture ends from where the finger
/// left the page.
class AppPageRoute<T> extends MaterialPageRoute<T> {
  AppPageRoute({
    required super.builder,
    super.settings,
    super.fullscreenDialog,
  });

  @override
  Simulation? createSimulation({required bool forward}) {
    final fallback = super.createSimulation(forward: forward);
    if (defaultTargetPlatform != TargetPlatform.android ||
        SemanticsBinding.instance.disableAnimations) {
      return fallback;
    }
    return _SlideSimulation(
      from: controller!.value,
      to: forward ? 1 : 0,
      duration: forward ? transitionDuration : reverseTransitionDuration,
    );
  }

  // The inherited one opens the page in full again before it closes it.
  @override
  void handleCommitBackGesture() {
    final navigator = this.navigator;
    final controller = this.controller;
    if (isCurrent) navigator?.pop();
    if (controller == null || !controller.isAnimating) {
      navigator?.didStopUserGesture();
      return;
    }
    late final AnimationStatusListener onEnd;
    onEnd = (_) {
      controller.removeStatusListener(onEnd);
      navigator?.didStopUserGesture();
    };
    controller.addStatusListener(onEnd);
  }
}

/// Moves at an even pace, which the transition then eases, but only once the
/// pictures of both pages are drawn. Taking them holds up a slow phone for
/// longer than a frame, and a slide already under way would skip ahead.
class _SlideSimulation extends Simulation {
  _SlideSimulation({
    required this.from,
    required this.to,
    required Duration duration,
  }) : _seconds =
           duration.inMicroseconds /
           Duration.microsecondsPerSecond *
           (to - from).abs(),
       // A page let go part way through a gesture is a picture already.
       _framesToWait = from == 0 || from == 1 ? 3 : 0;

  final double from;
  final double to;
  final double _seconds;

  /// One frame to take the pictures, and two for the phone to catch up.
  int _framesToWait;
  double _lastTime = 0;
  double _start = 0;

  /// Not quite at rest, which is what has the pictures taken.
  static const _nudge = 0.0001;

  @override
  double x(double time) {
    if (time == 0 && _framesToWait > 0) return from;
    if (time > _lastTime && _framesToWait > 0) {
      _framesToWait--;
      _start = time;
    }
    _lastTime = time;
    final moved = _seconds == 0 ? 1.0 : (time - _start) / _seconds;
    return from + (to - from) * moved.clamp(_nudge, 1.0);
  }

  @override
  double dx(double time) =>
      _framesToWait > 0 || isDone(time) ? 0 : (to - from).sign;

  @override
  bool isDone(double time) => _framesToWait == 0 && time - _start >= _seconds;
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
  settings: screenSettings(page),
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
  Future<T?> push<T>(Widget page) => Navigator.of(
    this,
  ).push<T>(AppPageRoute(settings: screenSettings(page), builder: (_) => page));

  /// Opens a task page, such as a form with a close button, that rises from
  /// the bottom. It closes with its button or the system back, not a swipe,
  /// so a half-filled form is not lost by accident.
  Future<T?> pushModal<T>(Widget page) => Navigator.of(this).push<T>(
    AppPageRoute(
      settings: screenSettings(page),
      builder: (_) => page,
      fullscreenDialog: true,
    ),
  );

  void replaceWith(Widget page) =>
      Navigator.of(this).pushReplacement<void, void>(fadeThroughRoute(page));

  void resetTo(Widget page) => Navigator.of(
    this,
  ).pushAndRemoveUntil<void>(fadeThroughRoute(page), (_) => false);

  void showMessage(String message) => ScaffoldMessenger.of(this)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
