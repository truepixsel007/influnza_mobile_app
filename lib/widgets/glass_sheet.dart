import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'liquid_glass.dart';

LinearGradient _tint(AppPalette colors) => LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [colors.sheet, colors.sheetEnd],
);

/// Opens a bottom sheet of frosted glass, with the page blurred behind it.
/// It is as tall as its content, up to the status bar.
Future<T?> showGlassSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  elevation: 0,
  barrierColor: context.colors.scrim,
  builder: (context) => _GlassSheet(child: Builder(builder: builder)),
);

class _GlassSheet extends StatelessWidget {
  const _GlassSheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LiquidGlass(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
    blur: 24,
    tint: _tint(context.colors),
    edgeToEdge: true,
    // Ripples and fields draw on this, above the glass.
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 16),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.muted.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Flexible(child: child),
        ],
      ),
    ),
  );
}

/// Opens a dialog of clear glass while the page behind it blurs. The page
/// blurs rather than the dialog, because a blur cannot fade in with it.
Future<T?> showGlassDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: context.colors.scrim,
  transitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (context, _, _) => SafeArea(child: Builder(builder: builder)),
  transitionBuilder: (context, animation, _, child) {
    final shown = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: shown,
      builder: (context, child) => BackdropFilter(
        filter: glassBlur(12 * shown.value),
        enabled: shown.value > 0.02,
        child: child,
      ),
      child: FadeTransition(
        opacity: shown,
        child: ScaleTransition(
          scale: Tween(begin: 0.94, end: 1.0).animate(shown),
          child: child,
        ),
      ),
    );
  },
);

/// The pane inside a [showGlassDialog].
class GlassDialog extends StatelessWidget {
  const GlassDialog({super.key, required this.child, this.featured = false});

  final Widget child;

  /// Brighter glass with rounder corners, a soft lavender edge and a shadow
  /// that lifts it off the page.
  final bool featured;

  static const _radius = BorderRadius.all(Radius.circular(28));
  static const _featuredRadius = BorderRadius.all(Radius.circular(30));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (featured) return _featured(colors);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: CustomPaint(
        painter: GlassBody(_radius, _tint(colors), gloss: 0),
        foregroundPainter: GlassRim(
          _radius,
          strength: 1 - 0.68 * colors.darkness,
        ),
        child: child,
      ),
    );
  }

  Widget _featured(AppPalette colors) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _featuredRadius,
        boxShadow: [
          // Only around the pane: it would show through the glass.
          BoxShadow(
            color: colors.shadow,
            blurRadius: 36,
            offset: const Offset(0, 14),
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: CustomPaint(
        painter: GlassBody(
          _featuredRadius,
          LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.sheet.withValues(alpha: 0.97),
              colors.sheetEnd.withValues(alpha: 0.93),
            ],
          ),
          gloss: 0,
        ),
        foregroundPainter: GlassRim(_featuredRadius, color: colors.outline),
        child: child,
      ),
    ),
  );
}
