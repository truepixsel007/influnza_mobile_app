import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Plus Jakarta Sans and the type scale built on it.
///
/// The bundled file is a variable font, so a [FontWeight] alone would draw the
/// regular weight. Set weights with [style] or [AppFontWeight.weight], which
/// also move the font's weight axis.
abstract final class AppTypography {
  static const fontFamily = 'Plus Jakarta Sans';

  static TextStyle style({
    double? size,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: weight,
    fontVariations: _axis(weight),
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    // The font's own space is narrow at text sizes.
    wordSpacing: 1,
  );

  /// The font's weight axis ends at 800.
  static List<FontVariation> _axis(FontWeight weight) => [
    FontVariation('wght', weight.value.clamp(200, 800).toDouble()),
  ];

  /// Headings are extra bold and tightly set, body text is medium with open
  /// line spacing, and labels are semi-bold.
  static final TextTheme textTheme = TextTheme(
    displayLarge: _heading(44, -0.8),
    displayMedium: _heading(40, -0.8),
    displaySmall: _heading(36, -0.6),
    headlineLarge: _heading(30, -0.7),
    headlineMedium: _heading(26, -0.6),
    headlineSmall: _heading(22, -0.45),
    titleLarge: _title(18, -0.25, FontWeight.w800),
    titleMedium: _title(15, -0.1, FontWeight.w700),
    titleSmall: _title(14, 0, FontWeight.w600),
    bodyLarge: _body(15, 1.5),
    bodyMedium: _body(14, 1.5),
    bodySmall: _body(12, 1.4),
    labelLarge: _label(14),
    labelMedium: _label(12),
    labelSmall: _label(11),
  ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

  static TextStyle _heading(double size, double spacing) => style(
    size: size,
    weight: FontWeight.w800,
    letterSpacing: spacing,
    height: 1.2,
  );

  static TextStyle _title(double size, double spacing, FontWeight weight) =>
      style(size: size, weight: weight, letterSpacing: spacing, height: 1.3);

  static TextStyle _body(double size, double height) =>
      style(size: size, weight: FontWeight.w500, height: height);

  static TextStyle _label(double size) =>
      style(size: size, weight: FontWeight.w600, height: 1.3);
}

extension AppFontWeight on TextStyle {
  /// Use in place of `copyWith(fontWeight: ...)`.
  TextStyle weight(FontWeight weight) =>
      copyWith(fontWeight: weight, fontVariations: AppTypography._axis(weight));
}
