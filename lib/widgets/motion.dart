import 'package:flutter/material.dart';

import '../core/navigation/app_navigation.dart';

/// Timings shared by the app's small animations. Page transitions are in
/// `app_navigation.dart`.
abstract final class AppMotion {
  static const press = Duration(milliseconds: 110);
  static const release = Duration(milliseconds: 260);
  static const swap = Duration(milliseconds: 300);
  static const entrance = Duration(milliseconds: 420);

  /// Between one item appearing and the next.
  static const stagger = Duration(milliseconds: 45);

  /// Whether the phone is set to remove animations.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}

/// Runs [start] once the frame being built is on screen. The first frame of
/// a full page can take long, and an animation started within it would count
/// that time and skip ahead.
void afterThisFrame(State state, VoidCallback start) =>
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (state.mounted) start();
    });

/// Shrinks a button or card a little while it is pressed. Hand the callback
/// to the `onHighlightChanged` of the [InkWell] inside, so that pressing a
/// button on a card moves the button and not the card.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.builder, this.scale = 0.97});

  final Widget Function(BuildContext context, ValueChanged<bool> onPressed)
  builder;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.press,
    reverseDuration: AppMotion.release,
  )..addStatusListener(_onStatus);
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
    reverseCurve: Curves.easeInBack,
  );
  bool _down = false;

  void _press(bool down) {
    _down = down;
    if (down) {
      if (!AppMotion.reduced(context)) _controller.forward();
    } else if (_controller.isCompleted) {
      _controller.reverse();
    }
    // A quick tap is let go before the press shows. It plays to the end
    // first, then springs back.
  }

  void _onStatus(AnimationStatus status) {
    if (status.isCompleted && !_down) _controller.reverse();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: Tween(begin: 1.0, end: widget.scale).animate(_curve),
    child: widget.builder(context, _press),
  );
}

/// The same press for Material's own buttons, set in the theme.
Widget pressedButtonLabel(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) {
  final down =
      states.contains(WidgetState.pressed) && !AppMotion.reduced(context);
  return AnimatedScale(
    scale: down ? 0.9 : 1,
    duration: down ? AppMotion.press : AppMotion.release,
    curve: down ? Curves.easeOut : Curves.easeOutBack,
    child: child ?? const SizedBox.shrink(),
  );
}

/// Pops a new icon in when [child] changes key, as when a heart fills.
class PopSwitcher extends StatelessWidget {
  const PopSwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.swap,
    switchInCurve: Curves.easeOutBack,
    switchOutCurve: const Interval(0.6, 1),
    transitionBuilder: (child, animation) =>
        ScaleTransition(scale: animation, child: child),
    child: child,
  );
}

/// Shows [skeleton] while [loading], then fades it away over the content.
class ContentSwitcher extends StatefulWidget {
  const ContentSwitcher({
    super.key,
    required this.loading,
    required this.skeleton,
    required this.builder,
  });

  final bool loading;
  final Widget skeleton;

  /// Builds the content. Not called while [loading].
  final WidgetBuilder builder;

  @override
  State<ContentSwitcher> createState() => _ContentSwitcherState();
}

class _ContentSwitcherState extends State<ContentSwitcher>
    with SingleTickerProviderStateMixin {
  late final _skeleton =
      AnimationController(
        vsync: this,
        duration: AppMotion.swap,
        value: widget.loading ? 1 : 0,
      )..addStatusListener((status) {
        // Takes the skeleton out of the tree once it has gone.
        if (status.isDismissed && mounted) setState(() {});
      });

  @override
  void didUpdateWidget(ContentSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.loading == oldWidget.loading) return;
    if (widget.loading) {
      _skeleton.value = 1;
    } else {
      afterThisFrame(this, () {
        if (!widget.loading) _skeleton.reverse();
      });
    }
  }

  @override
  void dispose() {
    _skeleton.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (!widget.loading)
        KeyedSubtree(
          key: const ValueKey('content'),
          child: Builder(builder: widget.builder),
        ),
      if (widget.loading || !_skeleton.isDismissed)
        IgnorePointer(
          key: const ValueKey('skeleton'),
          child: FadeTransition(opacity: _skeleton, child: widget.skeleton),
        ),
    ],
  );
}

/// A [ListView] whose children fade and rise into place, one after another,
/// when the page opens and when loaded content takes a skeleton's place.
///
/// Each child moves in once: scrolling back to it does not play it again.
/// Children that repeat, such as cards, need a key of their own.
class EntranceList extends StatefulWidget {
  const EntranceList({
    super.key,
    required this.children,
    this.controller,
    this.physics,
    this.padding,
  });

  final List<Widget> children;
  final ScrollController? controller;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;

  @override
  State<EntranceList> createState() => _EntranceListState();
}

class _EntranceListState extends State<EntranceList> {
  final _shown = <Object>{};
  bool _scrolled = false;

  /// Notes that [id] is on screen. False when it already was.
  bool _show(Object id) => _shown.add(id);

  List<Widget> _entrances() {
    final counts = <Type, int>{};
    final ids = <Object>{};
    final children = <Widget>[];
    var order = 0;
    for (final child in widget.children) {
      final type = child.runtimeType;
      final nth = counts[type] = (counts[type] ?? 0) + 1;
      final Object id = child.key ?? (type, nth);
      ids.add(id);
      final key = ValueKey<Object>(id);
      children.add(
        child is SizedBox && child.child == null
            ? KeyedSubtree(key: key, child: child)
            : _Entrance(
                key: key,
                list: this,
                id: id,
                order: _shown.contains(id) ? 0 : order++,
                child: child,
              ),
      );
    }
    // A child that has gone moves in afresh if it comes back.
    _shown.retainAll(ids);
    return children;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) {
          if (notification.depth == 0) _scrolled = true;
          return false;
        },
        child: ListView(
          controller: widget.controller,
          physics: widget.physics,
          padding: widget.padding,
          children: _entrances(),
        ),
      );
}

class _Entrance extends StatefulWidget {
  const _Entrance({
    super.key,
    required this.list,
    required this.id,
    required this.order,
    required this.child,
  });

  final _EntranceListState list;
  final Object id;
  final int order;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance>
    with SingleTickerProviderStateMixin {
  static const _rise = 18.0;

  /// Past this many, children come in together rather than keep one waiting.
  static const _maxOrder = 7;

  late final AnimationController _controller;
  late final CurvedAnimation _shown;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final delay = widget.list._scrolled
        ? Duration.zero
        : AppMotion.stagger * widget.order.clamp(0, _maxOrder);
    final total = AppMotion.entrance + delay;
    _controller = AnimationController(vsync: this, duration: total);
    _shown = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // A page that slides in as a picture must have its content in place.
    if (widget.list._show(widget.id) &&
        !AppMotion.reduced(context) &&
        !PageSnapshot.isOpening(context)) {
      afterThisFrame(this, _controller.forward);
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _shown.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    child: MatrixTransition(
      animation: _shown,
      onTransform: (shown) =>
          Matrix4.translationValues(0, _rise * (1 - shown), 0),
      child: widget.child,
    ),
  );
}
