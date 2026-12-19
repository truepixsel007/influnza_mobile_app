import 'package:flutter/material.dart';

/// INFLUNZA brand palette. Every screen reads its colours from here.
abstract final class AppColors {
  static const primary = Color(0xFF8B5CF6);
  static const pink = Color(0xFFF9A8D4);
  static const lavender = Color(0xFFF3E8FF);
  static const background = Color(0xFFFCF9FF);

  /// Darker primary for small text and links, where [primary] on white does
  /// not reach a 4.5:1 contrast ratio.
  static const primaryDeep = Color(0xFF6D28D9);
  static const pinkDeep = Color(0xFFDB2777);
  static const pinkSoft = Color(0xFFFDE7F3);

  static const ink = Color(0xFF27104F);
  static const muted = Color(0xFF6B6280);
  static const outline = Color(0xFFE9DFF8);
  static const disabled = Color(0xFFE4DAF6);

  static const success = Color(0xFF047857);
  static const successSoft = Color(0xFFDDF7EC);
  static const error = Color(0xFFC81E4A);
  static const errorSoft = Color(0xFFFFE8EE);
  static const warning = Color(0xFF9A5B00);
  static const warningSoft = Color(0xFFFFF1D6);

  /// Purple to pink, both deep enough for white labels.
  static const buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF7C3AED), Color(0xFFD9308A)],
  );

  static const cover = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B5CF6), Color(0xFFB57BF0), pink],
  );

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE5D6FF), Color(0xFFF3E1FF), Color(0xFFFFDDEE)],
  );

  static const pageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF6EEFF), background, Color(0xFFFFF5FA)],
  );
}

/// Glossy two-tone gradients used by the colourful icon tiles.
enum IconTone {
  purple([Color(0xFFB794FF), Color(0xFF7C3AED)], Color(0xFFF1E8FF)),
  pink([Color(0xFFFF9CCB), Color(0xFFEC4899)], Color(0xFFFFE9F4)),
  blue([Color(0xFF8CC4FF), Color(0xFF3B82F6)], Color(0xFFE6F1FF)),
  orange([Color(0xFFFFC978), Color(0xFFF97316)], Color(0xFFFFF0DF)),
  green([Color(0xFF7BE3B8), Color(0xFF10B981)], Color(0xFFE2F8EE));

  const IconTone(this.colors, this.soft);

  final List<Color> colors;
  final Color soft;
}
