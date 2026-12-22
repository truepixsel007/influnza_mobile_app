import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Blur of the page behind glass, [sigma] strong.
ImageFilter glassBlur(double sigma) =>
    ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);

/// A pane of frosted glass in the style of iOS Liquid Glass: the page behind
/// is blurred and its colours lifted, a milky tint keeps text on top
/// readable, a soft gloss lights the upper half, and a bright rim catches the
/// light on the top-left edge.
///
/// For glass that floats over moving content: the bottom bars and sheets.
/// It looks the same on Android and iOS. Cards use `GlassPanel`.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.borderRadius,
    this.child,
    this.tint,
    this.blur = 18,
    this.shadows = defaultShadows,
    this.edgeToEdge = false,
  });

  final BorderRadius borderRadius;
  final Widget? child;

  /// Paint over the blur. Defaults to a milky white, or a deep purple in
  /// dark mode, solid enough to keep labels readable over any page.
  final Gradient? tint;
  final double blur;
  final List<BoxShadow> shadows;

  /// Whether the pane runs off the sides and bottom of the screen. Only its
  /// top edge is lit then.
  final bool edgeToEdge;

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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: borderRadius, boxShadow: shadows),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.compose(
            outer: _saturate(1.7),
            inner: glassBlur(blur),
          ),
          child: CustomPaint(
            painter: GlassBody(
              borderRadius,
              tint ??
                  LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [colors.glass, colors.glassEnd],
                  ),
              // Dark glass catches far less light.
              gloss: 0.34 - 0.24 * colors.darkness,
              edgeToEdge: edgeToEdge,
            ),
            foregroundPainter: GlassRim(
              borderRadius,
              strength: 1 - 0.68 * colors.darkness,
              edgeToEdge: edgeToEdge,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Where light fades out on glass that runs off the screen.
Rect _topEdge(Size size) => Rect.fromLTWH(0, 0, size.width, 44);

/// The tint, the light inside the edge and the gloss on the upper half.
class GlassBody extends CustomPainter {
  const GlassBody(
    this.radius,
    this.tint, {
    required this.gloss,
    this.edgeToEdge = false,
  });

  final BorderRadius radius;
  final Gradient tint;

  /// How strong the light on the upper half is.
  final double gloss;

  /// See [LiquidGlass.edgeToEdge].
  final bool edgeToEdge;

  static const _edge = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = radius.toRRect(rect);
    canvas.drawRRect(shape, Paint()..shader = tint.createShader(rect));
    // Light gathers inside the rim, as in a thick piece of glass.
    canvas
      ..save()
      ..clipRRect(shape)
      ..drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _edge
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.12 + gloss),
              Colors.white.withValues(alpha: edgeToEdge ? 0 : 0.12 + gloss),
            ],
          ).createShader(edgeToEdge ? _topEdge(size) : rect)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, _edge / 2),
      )
      ..restore();
    final upperHalf = edgeToEdge
        ? _topEdge(size)
        : Rect.fromLTWH(0, 0, size.width, size.height * 0.55);
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: gloss),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(upperHalf),
    );
  }

  @override
  bool shouldRepaint(GlassBody old) =>
      old.radius != radius ||
      old.tint != tint ||
      old.gloss != gloss ||
      old.edgeToEdge != edgeToEdge;
}

/// The glass edge: bright where light falls on the top-left, fading along
/// the sides, with a faint lift again at the bottom-right. A hairline just
/// outside it keeps the edge visible over white pages.
class GlassRim extends CustomPainter {
  const GlassRim(
    this.radius, {
    this.strength = 1,
    this.color,
    this.edgeToEdge = false,
  });

  final BorderRadius radius;

  /// From 0 to 1, how bright the rim is.
  final double strength;

  /// A plain edge in this colour, in place of the light.
  final Color? color;

  /// See [LiquidGlass.edgeToEdge].
  final bool edgeToEdge;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (color case final color?) {
      canvas.drawRRect(
        radius.toRRect(rect).deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = color,
      );
      return;
    }
    if (edgeToEdge) {
      canvas.drawRRect(
        radius.toRRect(rect).deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.9 * strength),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(_topEdge(size)),
      );
      return;
    }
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
      old.radius != radius ||
      old.strength != strength ||
      old.color != color ||
      old.edgeToEdge != edgeToEdge;
}
