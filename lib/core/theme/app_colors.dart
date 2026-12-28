import 'package:flutter/material.dart';

/// INFLUNZA brand colours that look the same in light and dark mode: fills
/// under white labels, and the brand gradients. Every colour that follows the
/// mode is in [AppPalette], read with `context.colors`.
abstract final class AppColors {
  static const primary = Color(0xFF8B5CF6);
  static const pink = Color(0xFFF9A8D4);

  /// Fills deep enough for white text. For coloured text and icons use
  /// [AppPalette.accent], [AppPalette.accentPink] and [AppPalette.error].
  static const primaryDeep = Color(0xFF6D28D9);
  static const pinkDeep = Color(0xFFDB2777);
  static const errorDeep = Color(0xFFC81E4A);

  /// Purple to pink, both deep enough for white labels.
  static const buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF7C3AED), Color(0xFFD9308A)],
  );

  /// Red to pink under white labels, for ending something.
  static const dangerGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [errorDeep, pinkDeep],
  );

  static const cover = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B5CF6), Color(0xFFB57BF0), pink],
  );
}

/// The colours that differ between light and dark mode. Read them with
/// `context.colors`; switching mode fades from one set to the other.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette._({
    required this.darkness,
    required this.background,
    required this.surface,
    required this.surfaceTint,
    required this.card,
    required this.cardEnd,
    required this.field,
    required this.sheet,
    required this.sheetEnd,
    required this.shadow,
    required this.frame,
    required this.ink,
    required this.muted,
    required this.outline,
    required this.disabled,
    required this.accent,
    required this.accentPink,
    required this.lavender,
    required this.pinkSoft,
    required this.success,
    required this.successSoft,
    required this.error,
    required this.errorSoft,
    required this.warning,
    required this.warningSoft,
    required this.snackBar,
    required this.scrim,
    required this.navIdle,
    required this.pageDot,
    required this.bone,
    required this.boneGlow,
    required this.glass,
    required this.glassEnd,
    required this.glowPurple,
    required this.glowPink,
    required this.glowLilac,
    required this.glowBlue,
    required this.pageGradient,
    required this.heroGradient,
  });

  /// 0 in light mode and 1 in dark, or between the two during the fade.
  final double darkness;

  /// Behind everything.
  final Color background;

  /// Menus and anything else that has to be solid.
  final Color surface;

  /// Tints a card that stands out.
  final Color surfaceTint;

  /// Glass cards, from the lit top-left corner to the bottom-right. See
  /// `GlassPanel`.
  final Color card;
  final Color cardEnd;

  /// Fields, chips, second buttons and panels set into a card.
  final Color field;

  /// Glass sheets and dialogs. Less see-through than cards, as a whole page
  /// lies behind them.
  final Color sheet;
  final Color sheetEnd;

  /// The soft shadow around glass.
  final Color shadow;

  /// The edge of cards, artwork and avatars.
  final Color frame;

  /// Headings and body text.
  final Color ink;

  /// Supporting text.
  final Color muted;

  /// Field borders and dividers.
  final Color outline;
  final Color disabled;

  /// Purple for small text, links and icons.
  final Color accent;
  final Color accentPink;

  /// Soft purple behind [accent].
  final Color lavender;
  final Color pinkSoft;
  final Color success;
  final Color successSoft;
  final Color error;
  final Color errorSoft;
  final Color warning;
  final Color warningSoft;

  /// Under white text.
  final Color snackBar;

  /// Over the page behind a dialog.
  final Color scrim;

  /// Tabs of the bottom bar that are not selected.
  final Color navIdle;
  final Color pageDot;

  /// Loading placeholders, and the light that passes over them.
  final Color bone;
  final Color boneGlow;

  /// Top of the glass bar.
  final Color glass;

  /// Bottom of the glass bar.
  final Color glassEnd;

  /// The soft lights on every page, which show through the glass.
  final Color glowPurple;
  final Color glowPink;
  final Color glowLilac;
  final Color glowBlue;
  final LinearGradient pageGradient;

  /// Under the 3D artwork.
  final LinearGradient heroGradient;

  static const light = AppPalette._(
    darkness: 0,
    background: Color(0xFFFCF9FF),
    surface: Color(0xFFFFFFFF),
    surfaceTint: Color(0xFFF9F5FF),
    card: Color(0xB8FFFFFF),
    cardEnd: Color(0x99FFFFFF),
    field: Color(0x8CFFFFFF),
    sheet: Color(0xDBFFFFFF),
    sheetEnd: Color(0xC7F7F0FF),
    shadow: Color(0x1F5B21B6),
    frame: Color(0xFFFFFFFF),
    ink: Color(0xFF27104F),
    muted: Color(0xFF625977),
    outline: Color(0xFFE9DFF8),
    disabled: Color(0xFFE4DAF6),
    accent: Color(0xFF6D28D9),
    accentPink: Color(0xFFDB2777),
    lavender: Color(0xFFF3E8FF),
    pinkSoft: Color(0xFFFDE7F3),
    success: Color(0xFF047857),
    successSoft: Color(0xFFDDF7EC),
    error: Color(0xFFBE1843),
    errorSoft: Color(0xFFFFE8EE),
    warning: Color(0xFF9A5B00),
    warningSoft: Color(0xFFFFF1D6),
    snackBar: Color(0xFF27104F),
    scrim: Color(0x7327104F),
    navIdle: Color(0xFF3F3558),
    pageDot: Color(0xFFD8C7F7),
    bone: Color(0xFFE8DDF8),
    boneGlow: Color(0xFFF4EDFF),
    glass: Color(0x94FFFFFF),
    glassEnd: Color(0x99F8F1FF),
    glowPurple: Color(0x668B5CF6),
    glowPink: Color(0x59F9A8D4),
    glowLilac: Color(0x4DC4A7FF),
    glowBlue: Color(0x598CC4FF),
    pageGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFF6EEFF), Color(0xFFFCF9FF), Color(0xFFFFF5FA)],
    ),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xBFE5D6FF), Color(0x99F3E1FF), Color(0xBFFFDDEE)],
    ),
  );

  static const dark = AppPalette._(
    darkness: 1,
    background: Color(0xFF120C1F),
    surface: Color(0xFF1E1631),
    surfaceTint: Color(0xFF281E40),
    card: Color(0x1CD9C8FF),
    cardEnd: Color(0x0FB79CFF),
    field: Color(0x10D9C8FF),
    sheet: Color(0xD12B2045),
    sheetEnd: Color(0xD61A1230),
    shadow: Color(0x52000000),
    frame: Color(0xFF33274F),
    ink: Color(0xFFF3EDFF),
    muted: Color(0xFFBDB3D3),
    outline: Color(0xFF3B2E58),
    disabled: Color(0xFF3B3052),
    accent: Color(0xFFC6A8FF),
    accentPink: Color(0xFFF783BD),
    lavender: Color(0xFF33245A),
    pinkSoft: Color(0xFF4A1F3E),
    success: Color(0xFF5EE0AE),
    successSoft: Color(0xFF143B34),
    error: Color(0xFFFFA3B8),
    errorSoft: Color(0xFF4A1B30),
    warning: Color(0xFFFFC66B),
    warningSoft: Color(0xFF43301A),
    snackBar: Color(0xFF43326B),
    scrim: Color(0xA6060310),
    navIdle: Color(0xFFD3C8E8),
    pageDot: Color(0xFF54427F),
    bone: Color(0xFF3E305E),
    boneGlow: Color(0xFF5D4A89),
    glass: Color(0xB03D3060),
    glassEnd: Color(0xB8241B3A),
    glowPurple: Color(0x4D7C3AED),
    glowPink: Color(0x2BDB2777),
    glowLilac: Color(0x336D28D9),
    glowBlue: Color(0x333B82F6),
    pageGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF1B1230), Color(0xFF120C1F), Color(0xFF170D22)],
    ),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xB35A3BB0), Color(0x8C6A3AA0), Color(0xA68A3B80)],
    ),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette._(
      darkness: darkness + (other.darkness - darkness) * t,
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceTint: mix(surfaceTint, other.surfaceTint),
      card: mix(card, other.card),
      cardEnd: mix(cardEnd, other.cardEnd),
      field: mix(field, other.field),
      sheet: mix(sheet, other.sheet),
      sheetEnd: mix(sheetEnd, other.sheetEnd),
      shadow: mix(shadow, other.shadow),
      frame: mix(frame, other.frame),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      outline: mix(outline, other.outline),
      disabled: mix(disabled, other.disabled),
      accent: mix(accent, other.accent),
      accentPink: mix(accentPink, other.accentPink),
      lavender: mix(lavender, other.lavender),
      pinkSoft: mix(pinkSoft, other.pinkSoft),
      success: mix(success, other.success),
      successSoft: mix(successSoft, other.successSoft),
      error: mix(error, other.error),
      errorSoft: mix(errorSoft, other.errorSoft),
      warning: mix(warning, other.warning),
      warningSoft: mix(warningSoft, other.warningSoft),
      snackBar: mix(snackBar, other.snackBar),
      scrim: mix(scrim, other.scrim),
      navIdle: mix(navIdle, other.navIdle),
      pageDot: mix(pageDot, other.pageDot),
      bone: mix(bone, other.bone),
      boneGlow: mix(boneGlow, other.boneGlow),
      glass: mix(glass, other.glass),
      glassEnd: mix(glassEnd, other.glassEnd),
      glowPurple: mix(glowPurple, other.glowPurple),
      glowPink: mix(glowPink, other.glowPink),
      glowLilac: mix(glowLilac, other.glowLilac),
      glowBlue: mix(glowBlue, other.glowBlue),
      pageGradient: LinearGradient.lerp(pageGradient, other.pageGradient, t)!,
      heroGradient: LinearGradient.lerp(heroGradient, other.heroGradient, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get colors => Theme.of(this).extension<AppPalette>()!;
}

/// Glossy two-tone gradients used by the colourful icon tiles.
enum IconTone {
  purple([Color(0xFFB794FF), Color(0xFF7C3AED)], Color(0xFFF1E8FF)),
  pink([Color(0xFFFF9CCB), Color(0xFFEC4899)], Color(0xFFFFE9F4)),
  blue([Color(0xFF8CC4FF), Color(0xFF3B82F6)], Color(0xFFE6F1FF)),
  orange([Color(0xFFFFC978), Color(0xFFF97316)], Color(0xFFFFF0DF)),
  green([Color(0xFF7BE3B8), Color(0xFF10B981)], Color(0xFFE2F8EE));

  const IconTone(this.colors, this._soft);

  final List<Color> colors;
  final Color _soft;

  /// A pale wash of the tone, to sit behind its icon.
  Color soft(AppPalette palette) => Color.lerp(
    _soft,
    Color.lerp(palette.surface, colors.last, 0.2),
    palette.darkness,
  )!;
}
