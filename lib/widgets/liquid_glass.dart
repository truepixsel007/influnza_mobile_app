import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// A pane of frosted glass in the style of iOS Liquid Glass: the page behind
/// is blurred and its colours lifted, a milky tint keeps text on top
/// readable, a soft gloss lights the upper half, and a bright rim catches the
/// light on the top-left edge.
///
/// Used by the bottom bar on every platform, so it looks the same on Android
/// and iOS.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.borderRadius,
    this.child,
    this.tint,
    this.blur = 16,
    this.shadows = defaultShadows,
  });

  final BorderRadius borderRadius;
  final Widget? child;

  /// Paint over the blur. Defaults to a milky white, light enough to keep
  /// dark labels readable over any page.
  final Gradient? tint;
  final double blur;
  final List<BoxShadow> shadows;

  static const defaultShadows = [
    BoxShadow(color: Color(0x246D28D9), blurRadius: 30, offset: Offset(0, 12)),
    BoxShadow(color: Color(0x0F000000), blurRadius: 3, offset: Offset(0, 1)),
  ];

  /// Raises colour saturation by [amount], so the page behind looks vivid
  /// through the glass instead of washed out by the blur.
  static ColorFilter _saturate(double amount) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final i = 1 - amount;
    return ColorFilter.matrix([
      r * i + amount, g * i, b * i, 0, 0, //
      r * i, g * i + amount, b * i, 0, 0, //
      r * i, g * i, b * i + amount, 0, 0, //
      0, 0, 0, 1, 0, //
    ]);
  }

  static final _defaultTint = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.white.withValues(alpha: 0.74),
      Color.lerp(
        Colors.white,
        AppColors.lavender,
        0.6,
      )!.withValues(alpha: 0.62),
    ],
  );

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: borderRadius, boxShadow: shadows),
    child: ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.compose(
          outer: _saturate(1.5),
          inner: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        ),
        child: CustomPaint(
          painter: _GlassBody(borderRadius, tint ?? _defaultTint),
          foregroundPainter: GlassRim(borderRadius),
          child: child,
        ),
      ),
    ),
  );
}

/// The tint and the gloss on the upper half.
class _GlassBody extends CustomPainter {
  const _GlassBody(this.radius, this.tint);

  final BorderRadius radius;
  final Gradient tint;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = radius.toRRect(rect);
    canvas.drawRRect(shape, Paint()..shader = tint.createShader(rect));
    final gloss = Rect.fromLTWH(0, 0, size.width, size.height * 0.55);
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(gloss),
    );
  }

  @override
  bool shouldRepaint(_GlassBody old) =>
      old.radius != radius || old.tint != tint;
}

/// The glass edge: bright where light falls on the top-left, fading along
/// the sides, with a faint lift again at the bottom-right. A hairline just
/// outside it keeps the edge visible over white pages.
class GlassRim extends CustomPainter {
  const GlassRim(this.radius, {this.strength = 1});

  final BorderRadius radius;

  /// From 0 to 1, how bright the rim is.
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      radius.toRRect(rect).deflate(0.25),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = AppColors.primaryDeep.withValues(alpha: 0.10 * strength),
    );
    canvas.drawRRect(
      radius.toRRect(rect).deflate(0.9),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.98 * strength),
            Colors.white.withValues(alpha: 0.42 * strength),
            Colors.white.withValues(alpha: 0.16 * strength),
            Colors.white.withValues(alpha: 0.7 * strength),
          ],
          stops: const [0, 0.3, 0.7, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(GlassRim old) =>
      old.radius != radius || old.strength != strength;
}
