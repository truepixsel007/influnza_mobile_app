import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/motion.dart';
import '../navigation/app_navigation.dart';
import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppRadii {
  static const double field = 18;
  static const double card = 24;
  static const double hero = 30;
}

abstract final class AppShadows {
  static List<BoxShadow> get button => [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.32),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];
}

abstract final class AppTheme {
  /// Dark system icons over light pages.
  static const lightOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Colors.transparent,
  );

  /// Light system icons over dark pages.
  static const darkOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
  );

  static SystemUiOverlayStyle overlayFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkOverlay : lightOverlay;

  /// How long switching between light and dark takes.
  static const switchDuration = Duration(milliseconds: 380);

  static final light = _build(Brightness.light, AppPalette.light);
  static final dark = _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette colors) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.pink,
      surface: colors.surface,
      onSurface: colors.ink,
      error: colors.error,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppTypography.fontFamily,
    );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      extensions: [colors],
      // Chips paint this under their own colour, which would hide the glass.
      canvasColor: Colors.transparent,
      progressIndicatorTheme: ProgressIndicatorThemeData(
        refreshBackgroundColor: colors.surface,
      ),
      badgeTheme: const BadgeThemeData(textColor: Colors.white),
      scaffoldBackgroundColor: colors.background,
      // The same slide and back gestures on iOS and Android.
      pageTransitionsTheme: appPageTransitions,
      textTheme: AppTypography.textTheme(colors.ink),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: overlayFor(brightness),
        titleTextStyle: AppTypography.style(
          color: colors.ink,
          size: 18,
          weight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.field,
        hintStyle: AppTypography.style(
          color: colors.muted,
          weight: FontWeight.w500,
        ),
        labelStyle: AppTypography.style(
          color: colors.muted,
          weight: FontWeight.w500,
        ),
        helperStyle: AppTypography.style(
          color: colors.muted,
          size: 12,
          weight: FontWeight.w500,
        ),
        errorStyle: AppTypography.style(
          color: colors.error,
          size: 12,
          weight: FontWeight.w500,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: border(colors.outline),
        enabledBorder: border(colors.outline),
        focusedBorder: border(AppColors.primary, 1.6),
        errorBorder: border(colors.error),
        focusedErrorBorder: border(colors.error, 1.6),
        errorMaxLines: 2,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.accent,
          textStyle: AppTypography.style(size: 14, weight: FontWeight.w700),
          foregroundBuilder: pressedButtonLabel,
        ),
      ),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(foregroundBuilder: pressedButtonLabel),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.ink,
          backgroundColor: colors.field,
          minimumSize: const Size(64, 56),
          side: BorderSide(color: colors.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.field),
          ),
          textStyle: AppTypography.style(size: 14, weight: FontWeight.w700),
          // A label shrinks to one line rather than breaking inside a word.
          foregroundBuilder: (context, states, child) => FittedBox(
            fit: BoxFit.scaleDown,
            child: pressedButtonLabel(context, states, child),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.field,
        selectedColor: AppColors.primaryDeep,
        checkmarkColor: Colors.white,
        showCheckmark: false,
        side: BorderSide(color: colors.outline),
        shape: const StadiumBorder(),
        labelStyle: AppTypography.style(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : colors.ink,
          ),
          size: 13,
          weight: FontWeight.w600,
        ),
        secondaryLabelStyle: AppTypography.style(
          color: Colors.white,
          size: 13,
          weight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.snackBar,
        contentTextStyle: AppTypography.style(
          color: Colors.white,
          size: 14,
          weight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: colors.disabled,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.outline, space: 1),
    );
  }
}

extension AppTextStyles on BuildContext {
  TextTheme get text => Theme.of(this).textTheme;
}

extension MutedText on TextStyle? {
  /// The style in the supporting text colour.
  TextStyle muted(BuildContext context) =>
      (this ?? const TextStyle()).copyWith(color: context.colors.muted);
}
