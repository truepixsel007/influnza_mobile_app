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

/// The app's main action, shown with the bar: a round button beside it on
/// iOS, a floating action button above it on Android.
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

/// How the bar sits on the screen.
enum NavBarLayout {
  /// A glass capsule floating above the home indicator, with a sliding lens
  /// behind the selected tab and a round action button beside it. As on iOS.
  floating,

  /// A glass bar along the bottom edge, running under the gesture bar or
  /// the system buttons, with a pill behind the selected icon and a
  /// floating action button above it on the right. As on Android.
  docked;

  static NavBarLayout of(BuildContext context) =>
      switch (Theme.of(context).platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => floating,
        _ => docked,
      };
}

/// The home screens' tab bar, in the WhatsApp layout: a few tabs, each an
/// icon over a short label, and one main action. Both layouts share the same
/// [LiquidGlass] material, icons, colours and motion, so the app looks the
/// same on each platform while sitting the way that platform expects.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.action,
    this.pager,
    this.layout,
  }) : assert(items.length >= 2 && items.length <= 5);

  final List<NavItem> items;

  /// Index into [items], or null when the open page has no tab.
  final int? selectedIndex;
  final ValueChanged<int> onSelected;
  final NavAction action;

  /// The pages behind the bar, one per item. While they are swiped, the
  /// highlight slides along under the finger instead of waiting for the end.
  final PageController? pager;

  /// Defaults to the platform's layout.
  final NavBarLayout? layout;

  /// Widest the tabs get, so they stay together on tablets and in landscape.
  static const _maxWidth = 540.0;

  @override
  Widget build(BuildContext context) {
    final strip = _TabStrip(
      items: items,
      selectedIndex: selectedIndex,
      onSelected: onSelected,
      pager: pager,
      layout: layout ?? NavBarLayout.of(context),
    );
    // Labels share a fixed-height bar, so they stop growing early.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: switch (strip.layout) {
        NavBarLayout.floating => _FloatingBar(strip: strip, action: action),
        NavBarLayout.docked => _DockedBar(strip: strip, action: action),
      },
    );
  }
}

class _FloatingBar extends StatelessWidget {
  const _FloatingBar({required this.strip, required this.action});

  final _TabStrip strip;
  final NavAction action;

  static const _height = 64.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    // Float just above the home indicator, and off the screen's edge where
    // there is none.
    final bottom = padding.bottom > 0
        ? math.max(padding.bottom - 8, 10.0)
        : 14.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14 + padding.left,
        0,
        14 + padding.right,
        bottom,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppNavBar._maxWidth),
          child: SizedBox(
            height: _height,
            child: Row(
              children: [
                Expanded(
                  child: LiquidGlass(
                    borderRadius: BorderRadius.circular(_height / 2),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: strip,
                    ),
                  ),
                ),
                const SizedBox(width: _gap),
                _ActionButton(
                  action: action,
                  size: _height,
                  radius: BorderRadius.circular(_height / 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockedBar extends StatelessWidget {
  const _DockedBar({required this.strip, required this.action});

  final _TabStrip strip;
  final NavAction action;

  static const _height = 70.0;
  static const _fab = 58.0;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(0, 0, 16 + padding.right, 14),
          child: _ActionButton(
            action: action,
            size: _fab,
            radius: BorderRadius.circular(18),
          ),
        ),
        LiquidGlass(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          shadows: const [
            BoxShadow(
              color: Color(0x1A6D28D9),
              blurRadius: 24,
              offset: Offset(0, -4),
            ),
          ],
          child: Padding(
            // The bar runs under the gesture bar or system buttons; the tabs
            // stay above them.
            padding: EdgeInsets.fromLTRB(
              8 + padding.left,
              0,
              8 + padding.right,
              padding.bottom,
            ),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppNavBar._maxWidth,
                ),
                child: SizedBox(height: _height, child: strip),
              ),
            ),
          ),
        ),
      ],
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
    required this.layout,
  });

  final List<NavItem> items;
  final int? selectedIndex;
  final ValueChanged<int> onSelected;
  final PageController? pager;
  final NavBarLayout layout;

  bool get _floating => layout == NavBarLayout.floating;

  /// A soft spring: the lens overshoots a little and settles, like iOS.
  static const _spring = Cubic(0.3, 1.3, 0.5, 1);

  Duration get _duration => _floating
      ? const Duration(milliseconds: 460)
      : const Duration(milliseconds: 320);
  Curve get _curve => _floating ? _spring : Curves.easeOutCubic;

  /// A slot's share of the bar: a fixed part for the icon, plus the label,
  /// so every label can be set at the same size.
  static int _weight(NavItem item) => 9 + item.label.length;

  /// Where [pager] is, from 0 to the last item, or null before it is laid out.
  double? _pageOf(PageController pager) {
    if (!pager.hasClients || !pager.position.hasContentDimensions) {
      return null;
    }
    return pager.page!.clamp(0, items.length - 1).toDouble();
  }

  /// The highlight for a slot at [left] that is [width] wide.
  Rect _highlight(double left, double width, double height) {
    if (_floating) return Rect.fromLTWH(left, 0, width, height);
    final pill = math.min(60.0, width - 6);
    return Rect.fromLTWH(
      left + (width - pill) / 2,
      _DockedTab.iconTop,
      pill,
      32,
    );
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
        child: _floating ? const _Lens() : const _Pill(),
      );
      final pager = this.pager;
      final height = constraints.maxHeight;
      return Stack(
        children: [
          if (pager == null)
            AnimatedPositioned.fromRect(
              duration: _duration,
              curve: _curve,
              rect: _highlight(leftOf(at), widthOf(at), height),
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
                  rect: _highlight(leftOf(page), widthOf(page), height),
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
                    layout: layout,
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

/// The glass lens behind the selected tab of the floating bar: brighter
/// than the bar, faintly tinted, with its own rim.
class _Lens extends StatelessWidget {
  const _Lens();

  static const _radius = BorderRadius.all(Radius.circular(27));

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const GlassRim(_radius, strength: 0.9),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(
              Colors.white,
              AppColors.primary,
              0.05,
            )!.withValues(alpha: 0.95),
            Color.lerp(
              Colors.white,
              AppColors.primary,
              0.14,
            )!.withValues(alpha: 0.85),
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

/// The pill behind the selected icon of the docked bar.
class _Pill extends StatelessWidget {
  const _Pill();

  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const GlassRim(_radius, strength: 0.7),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withValues(alpha: 0.16),
            AppColors.primary.withValues(alpha: 0.24),
          ],
        ),
      ),
    ),
  );
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.isSelected,
    required this.layout,
    required this.onTap,
  });

  final NavItem item;
  final bool isSelected;
  final NavBarLayout layout;
  final VoidCallback onTap;

  static const _idle = Color(0xFF3F3558);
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
        tween: ColorTween(end: isSelected ? AppColors.primaryDeep : _idle),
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
                  size: layout == NavBarLayout.floating ? 11 : 12,
                  weight: isSelected ? FontWeight.w800 : FontWeight.w600,
                ),
                child: Text(item.label, maxLines: 1),
              ),
            ),
          );
          return switch (layout) {
            NavBarLayout.floating => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [icon, const SizedBox(height: 2), label],
            ),
            NavBarLayout.docked => _DockedTab(icon: icon, label: label),
          };
        },
      ),
    ),
  );
}

/// Icon centred on the pill, label under it, as Material lays them out.
class _DockedTab extends StatelessWidget {
  const _DockedTab({required this.icon, required this.label});

  final Widget icon;
  final Widget label;

  /// Where the pill starts, from the top of the bar.
  static const iconTop = 10.0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: iconTop),
      SizedBox(height: 32, child: Center(child: icon)),
      const SizedBox(height: 4),
      label,
    ],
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
              border: Border.all(color: Colors.white, width: 1.5),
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

/// The main action in the brand gradient, seen through the same glass as
/// the bar: a circle on iOS, a rounded square on Android.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.action,
    required this.size,
    required this.radius,
  });

  final NavAction action;
  final double size;
  final BorderRadius radius;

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
            borderRadius: radius,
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
      child: IndexedStack(index: widget.index, children: widget.children),
    ),
  );
}
