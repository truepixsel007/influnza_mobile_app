import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Colourful icon tile with a top highlight and tinted shadow, so plain
/// Material icons sit well beside the 3D artwork.
class GlossyIcon extends StatelessWidget {
  const GlossyIcon(this.icon, {super.key, required this.tone, this.size = 46});

  final IconData icon;
  final IconTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.34);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tone.colors,
        ),
        boxShadow: [
          BoxShadow(
            color: tone.colors.last.withValues(alpha: 0.32),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [
            Colors.white.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0),
          ],
        ),
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: size * 0.54,
        shadows: [
          Shadow(
            color: tone.colors.last.withValues(alpha: 0.7),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
