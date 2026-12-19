import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Page gradient with soft purple and pink glows in the corners.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: AppColors.pageGradient),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const _Glow(
          Alignment.topRight,
          Offset(150, -150),
          340,
          Color(0x668B5CF6),
        ),
        const _Glow(
          Alignment.centerLeft,
          Offset(-170, -40),
          320,
          Color(0x59F9A8D4),
        ),
        const _Glow(
          Alignment.bottomRight,
          Offset(170, -30),
          340,
          Color(0x4DC4A7FF),
        ),
        child,
      ],
    ),
  );
}

class _Glow extends StatelessWidget {
  const _Glow(this.alignment, this.offset, this.size, this.color);

  final Alignment alignment;
  final Offset offset;
  final double size;
  final Color color;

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
            gradient: RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
            ),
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
