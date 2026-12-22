import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'liquid_glass.dart';

/// A see-through pane for cards and tabs: the page's lights shine through it,
/// a rim catches the light, and a soft shadow lifts it off the page.
///
/// It does not blur, because the page behind it is already a smooth blur of
/// colour: blurring that again would look the same, and dozens of blurs on a
/// scrolling page would slow the phone down. Glass that text or pictures pass
/// behind is [LiquidGlass].
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.borderRadius,
    this.child,
    this.color,
    this.gradient,
    this.borderColor,
  });

  final BorderRadius borderRadius;
  final Widget? child;

  /// Tints the glass.
  final Color? color;

  /// Fills the pane instead of clear or tinted glass.
  final Gradient? gradient;

  /// A coloured edge in place of the lit rim.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = this.color;
    return CustomPaint(
      painter: _PanelPainter(
        borderRadius,
        fill:
            gradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: color == null
                  ? [colors.card, colors.cardEnd]
                  : [
                      color.withValues(alpha: 0.82 * color.a),
                      color.withValues(alpha: 0.52 * color.a),
                    ],
            ),
        shadow: colors.shadow,
      ),
      foregroundPainter: GlassRim(
        borderRadius,
        strength: 1 - 0.72 * colors.darkness,
        color: borderColor,
      ),
      child: child,
    );
  }
}

class _PanelPainter extends CustomPainter {
  const _PanelPainter(this.radius, {required this.fill, required this.shadow});

  final BorderRadius radius;
  final Gradient fill;
  final Color shadow;

  static const _blur = 14.0;
  static const _drop = Offset(0, 8);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = radius.toRRect(rect);
    // The shadow falls around the glass, never under it: seen through the
    // pane it would look like dirt.
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(_blur * 3 + _drop.dy))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.shift(_drop),
        Paint()
          ..color = shadow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, _blur),
      )
      ..restore()
      ..drawRRect(shape, Paint()..shader = fill.createShader(rect));
  }

  @override
  bool shouldRepaint(_PanelPainter old) =>
      old.radius != radius || old.fill != fill || old.shadow != shadow;
}
