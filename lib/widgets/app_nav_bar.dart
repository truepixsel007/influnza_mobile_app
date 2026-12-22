import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import 'liquid_glass.dart';

class NavItem {
  const NavItem(this.label, this.icon, this.selectedIcon, {this.badge = 0});

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// Count shown on the icon, such as items in the cart. Hidden at zero.
  final int badge;
}

/// The app's main action, shown as a round button beside the bar.
class NavAction {
  const NavAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

/// The home screens' tab bar, in the WhatsApp layout: a few tabs, each an
/// icon over a short label, in a glass capsule that floats above the bottom
/// edge, with one round main action beside it. A lens slides behind the
/// selected tab. It looks and moves the same on Android and iOS; only the
/// space under it follows the system's own navigation.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.action,
    this.pager,
  }) : assert(items.length >= 2 && items.length <= 5);

  final List<NavItem> items;

  /// Index into [items], or null when the open page has no tab.
  final int? selectedIndex;
  final ValueChanged<int> onSelected;
  final NavAction action;

  /// The pages behind the bar, one per item. While they are swiped, the
  /// highlight slides along under the finger instead of waiting for the end.
  final PageController? pager;

  /// Widest the tabs get, so they stay together on tablets and in landscape.
  static const _maxWidth = 540.0;

  static const _height = 64.0;
  static const _gap = 10.0;

  /// The system's bottom inset is at most this tall for a home indicator or
  /// a gesture bar, and taller for Android's back, home and recents buttons.
  static const _maxGestureInset = 40.0;

  /// How far the bar floats above the screen's bottom edge.
  static double _bottomGap(double inset) {
    if (inset <= 0) return 14;
    // Buttons need their whole strip; the bar must not cover them.
    if (inset > _maxGestureInset) return inset + 8;
    // The thin gesture line leaves room to sit a little closer, but it is
    // up to 14 high itself, so keep a clear gap above it.
    return math.max(inset - 8, 24);
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    // Labels share a fixed-height bar, so they stop growing early.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12 + padding.left,
          0,
          12 + padding.right,
          _bottomGap(padding.bottom),
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: SizedBox(
              height: _height,
              child: Row(
                children: [
                  Expanded(
                    child: LiquidGlass(
                      borderRadius: BorderRadius.circular(_height / 2),
                      child: Padding(
                        padding: const EdgeInsets.all(5),
                        child: _TabStrip(
                          items: items,
                          selectedIndex: selectedIndex,
                          onSelected: onSelected,
                          pager: pager,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  _ActionButton(action: action, size: _height),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The tabs, and the highlight that slides to the selected one.
class _TabStrip extends StatelessWidget {
  const _TabStrip({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.pager,
  });

  final List<NavItem> items;
  final int? selectedIndex;
  final ValueChanged<int> onSelected;
  final PageController? pager;

  /// A soft spring: the lens overshoots a little and settles, like iOS glass.
  static const _spring = Cubic(0.3, 1.3, 0.5, 1);

  static const _duration = Duration(milliseconds: 460);

  /// A slot's share of the bar: a fixed part for the icon, plus the label,
  /// so every label can be set at the same size.
  static int _weight(NavItem item) => 5 + item.label.length;

  /// Where [pager] is, from 0 to the last item, or null before it is laid out.
  double? _pageOf(PageController pager) {
    if (!pager.hasClients || !pager.position.hasContentDimensions) {
      return null;
    }
    return pager.page!.clamp(0, items.length - 1).toDouble();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final weights = [for (final item in items) _weight(item)];
      final unit = constraints.maxWidth / weights.reduce((a, b) => a + b);
      double leftOf(num i) {
        final whole = i.floor();
        final start = unit * weights.take(whole).fold(0, (a, b) => a + b);
        if (whole >= items.length - 1) return start;
        return start + unit * weights[whole] * (i - whole);
      }

      double widthOf(num i) {
        final from = i.floor();
        final to = math.min(from + 1, items.length - 1);
        return unit *
            lerpDouble(weights[from], weights[to], (i - from).toDouble())!;
      }

      final selected = selectedIndex;
      final at = selected ?? 0;
      final highlight = AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: selected == null ? 0 : 1,
        child: const _Lens(),
      );
      final pager = this.pager;
      final height = constraints.maxHeight;
      return Stack(
        children: [
          if (pager == null)
            AnimatedPositioned.fromRect(
              duration: _duration,
              curve: _spring,
              rect: Rect.fromLTWH(leftOf(at), 0, widthOf(at), height),
              child: highlight,
            )
          else
            ListenableBuilder(
              listenable: pager,
              builder: (context, child) {
                // Between two tabs, the highlight sits between them and
                // takes on a width between theirs.
                final page = _pageOf(pager) ?? at.toDouble();
                return Positioned.fromRect(
                  rect: Rect.fromLTWH(leftOf(page), 0, widthOf(page), height),
                  child: child!,
                );
              },
              child: highlight,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  flex: weights[i],
                  child: _Tab(
                    item: items[i],
                    isSelected: i == selected,
                    onTap: () {
                      if (i != selected) HapticFeedback.selectionClick();
                      onSelected(i);
                    },
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );
}

/// The glass lens behind the selected tab: brighter than the bar,
/// faintly tinted, with its own rim.
class _Lens extends StatelessWidget {
  const _Lens();

  static const _radius = BorderRadius.all(Radius.circular(27));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CustomPaint(
      foregroundPainter: GlassRim(
        _radius,
        strength: 0.9 - 0.6 * colors.darkness,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: _radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(
                colors.surface,
                AppColors.primary,
                0.12 + 0.3 * colors.darkness,
              )!.withValues(alpha: 0.78),
              Color.lerp(
                colors.surface,
                AppColors.primary,
                0.26 + 0.02 * colors.darkness,
              )!.withValues(alpha: 0.6),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDeep.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final NavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  static const _fade = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    label: item.label,
    value: item.badge > 0 ? '${item.badge} items' : null,
    excludeSemantics: true,
    child: _Pressable(
      onTap: onTap,
      child: TweenAnimationBuilder<Color?>(
        duration: _fade,
        tween: ColorTween(
          end: isSelected ? context.colors.accent : context.colors.navIdle,
        ),
        builder: (context, color, _) {
          final icon = _BadgeIcon(
            count: item.badge,
            child: AnimatedSwitcher(
              duration: _fade,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: Tween(begin: 0.7, end: 1.0).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Icon(
                isSelected ? item.selectedIcon : item.icon,
                key: ValueKey(isSelected),
                color: color,
                size: 24,
              ),
            ),
          );
          final label = Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedDefaultTextStyle(
                duration: _fade,
                style: AppTypography.style(
                  color: color,
                  size: 11,
                  weight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  height: 1.2,
                ),
                child: Text(item.label, maxLines: 1),
              ),
            ),
          );
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [icon, const SizedBox(height: 4), label],
          );
        },
      ),
    ),
  );
}

/// An icon with a count bubble on its top right that pops in and out.
class _BadgeIcon extends StatelessWidget {
  const _BadgeIcon({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      Positioned(
        top: -7,
        right: -11,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 300),
          curve: count > 0 ? Curves.easeOutBack : Curves.easeIn,
          scale: count > 0 ? 1 : 0,
          child: Container(
            constraints: const BoxConstraints(minWidth: 19),
            height: 19,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.pinkDeep,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.colors.surface, width: 1.5),
            ),
            child: Text(
              count > 99 ? '99+' : '${math.max(count, 1)}',
              style: AppTypography.style(
                color: Colors.white,
                size: 10,
                weight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// The main action: a circle in the brand gradient, seen through the same
/// glass as the bar.
class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action, required this.size});

  final NavAction action;
  final double size;

  static final _tint = SweepGradient(
    colors: [
      for (final color in const [
        Color(0xFF7C3AED),
        Color(0xFFD9308A),
        Color(0xFFF97316),
        Color(0xFFD9308A),
        Color(0xFF7C3AED),
      ])
        color.withValues(alpha: 0.94),
    ],
    stops: const [0, 0.35, 0.55, 0.75, 1],
    transform: const GradientRotation(-math.pi / 2),
  );

  @override
  Widget build(BuildContext context) => Tooltip(
    message: action.label,
    excludeFromSemantics: true,
    child: Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: _Pressable(
        onTap: () {
          HapticFeedback.lightImpact();
          action.onTap();
        },
        pressedScale: 0.88,
        child: SizedBox.square(
          dimension: size,
          child: LiquidGlass(
            borderRadius: BorderRadius.circular(size / 2),
            tint: _tint,
            shadows: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
            child: Icon(action.icon, color: Colors.white, size: 30),
          ),
        ),
      ),
    ),
  );
}

/// Shrinks its child while a finger is down, and springs back on release.
class _Pressable extends StatefulWidget {
  const _Pressable({
    required this.onTap,
    required this.child,
    this.pressedScale = 0.9,
  });

  final VoidCallback onTap;
  final Widget child;
  final double pressedScale;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _set(true),
    onTapUp: (_) => _set(false),
    onTapCancel: () => _set(false),
    onTap: widget.onTap,
    child: AnimatedScale(
      duration: Duration(milliseconds: _down ? 90 : 260),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      scale: _down ? widget.pressedScale : 1,
      child: widget.child,
    ),
  );
}

/// An [IndexedStack] that fades and lifts the new tab in, keeping the state
/// and scroll position of every tab.
class FadeIndexedStack extends StatefulWidget {
  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.015),
        end: Offset.zero,
      ).animate(_curve),
      child: IndexedStack(
        index: widget.index,
        children: [
          // The same creator can be on both pages, and only the one in view
          // may lend its picture to a hero flight.
          for (final (i, child) in widget.children.indexed)
            HeroMode(enabled: i == widget.index, child: child),
        ],
      ),
    ),
  );
}
