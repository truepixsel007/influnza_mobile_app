import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Page gradient with soft lights in purple, pink and blue, which glass cards
/// pick up as they scroll over them.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child, this.plain = false});

  final Widget child;

  /// Only the three corner lights, as in the native launch image that the
  /// splash screen continues.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: colors.pageGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Glow(
            Alignment.topRight,
            const Offset(150, -150),
            340,
            colors.glowPurple,
          ),
          _Glow(
            Alignment.centerLeft,
            const Offset(-170, -40),
            320,
            colors.glowPink,
          ),
          _Glow(
            Alignment.bottomRight,
            const Offset(170, -30),
            340,
            colors.glowLilac,
          ),
          if (!plain) ...[
            _Glow(
              const Alignment(-1, -0.72),
              const Offset(-120, 0),
              300,
              colors.glowBlue,
              soft: true,
            ),
            _Glow(
              const Alignment(1, -0.12),
              const Offset(130, 0),
              360,
              colors.glowPink,
              soft: true,
            ),
            _Glow(
              const Alignment(-1, 0.62),
              const Offset(-110, 0),
              380,
              colors.glowPurple,
              soft: true,
            ),
          ],
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow(
    this.alignment,
    this.offset,
    this.size,
    this.color, {
    this.soft = false,
  });

  final Alignment alignment;
  final Offset offset;
  final double size;
  final Color color;

  /// Spreads the light evenly, without a bright spot in the middle.
  final bool soft;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: alignment,
      child: Transform.translate(
        offset: offset,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: soft
                ? RadialGradient(
                    stops: const [0, 0.3, 0.65, 1],
                    colors: [
                      for (final share in const [0.8, 0.66, 0.24, 0.0])
                        color.withValues(alpha: color.a * share),
                    ],
                  )
                : RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      ),
    ),
  );
}

/// Centres content and caps its width on tablets and foldables.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child, this.maxWidth = 620});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
