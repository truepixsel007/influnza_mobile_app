import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_typography.dart';
import 'glass_sheet.dart';
import 'motion.dart';
import 'adaptive_rows.dart';

/// Asks before doing something, with an icon, a short question and two clear
/// buttons. True only when the user confirms: Cancel, the back button and a
/// tap outside all count as no.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',

  /// Shows the icon and the confirm button in red, for something that ends
  /// or removes what the user has.
  bool destructive = false,

  /// A larger, brighter version for the big moments, such as signing out.
  bool featured = false,
}) async =>
    await showGlassDialog<bool>(
      context,
      builder: (context) => _ConfirmDialog(
        icon: icon,
        title: title,
        message: message,
        cancelLabel: cancelLabel,
        confirmLabel: confirmLabel,
        destructive: destructive,
        featured: featured,
      ),
    ) ??
    false;

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({
    required this.icon,
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.destructive,
    required this.featured,
  });

  final IconData icon;
  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final bool destructive;
  final bool featured;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  bool _answered = false;

  /// Only the first tap counts, so a double tap cannot answer twice.
  void _answer(bool confirmed) {
    if (_answered) return;
    _answered = true;
    Navigator.pop(context, confirmed);
  }

  @override
  Widget build(BuildContext context) {
    final _ConfirmDialog(
      :icon,
      :title,
      :message,
      :cancelLabel,
      :confirmLabel,
      :destructive,
      :featured,
    ) = widget;
    if (featured) return _featured(context);
    final short = _isShort(context);
    final accent = destructive ? context.colors.error : context.colors.accent;
    final soft = destructive
        ? context.colors.errorSoft
        : context.colors.lavender;
    return GlassDialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: short
              ? const EdgeInsets.fromLTRB(22, 14, 22, 16)
              : const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The accent on a soft disc, with a fainter ring around it.
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: soft.withValues(alpha: 0.5),
                ),
                child: Container(
                  width: short ? 44 : 60,
                  height: short ? 44 : 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: soft,
                  ),
                  child: Icon(icon, size: 28, color: accent),
                ),
              ),
              SizedBox(height: short ? 8 : 16),
              Semantics(
                namesRoute: true,
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: context.text.titleLarge,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium.muted(context),
              ),
              SizedBox(height: short ? 14 : 24),
              EqualRow(
                buttons: true,
                children: [
                  _DialogButton(
                    label: cancelLabel,
                    background: context.colors.lavender,
                    foreground: context.colors.accent,
                    onPressed: () => _answer(false),
                  ),
                  _DialogButton(
                    label: confirmLabel,
                    background: destructive
                        ? AppColors.errorDeep
                        : AppColors.primaryDeep,
                    foreground: Colors.white,
                    onPressed: () => _answer(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A phone in landscape, where the full spacing would push the buttons out.
  static bool _isShort(BuildContext context) =>
      MediaQuery.sizeOf(context).height < 420;

  Widget _featured(BuildContext context) {
    final colors = context.colors;
    final destructive = widget.destructive;
    final short = _isShort(context);
    return GlassDialog(
      featured: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: short
              ? const EdgeInsets.fromLTRB(24, 16, 24, 16)
              : const EdgeInsets.fromLTRB(24, 30, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: short ? 56 : 76,
                height: short ? 56 : 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: destructive ? colors.pinkSoft : colors.lavender,
                ),
                child: Icon(
                  widget.icon,
                  size: 32,
                  color: destructive ? colors.accentPink : colors.accent,
                ),
              ),
              SizedBox(height: short ? 10 : 20),
              Semantics(
                namesRoute: true,
                header: true,
                child: Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: context.text.headlineSmall,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.message,
                textAlign: TextAlign.center,
                style: context.text.bodyLarge.muted(context),
              ),
              SizedBox(height: short ? 16 : 28),
              EqualRow(
                buttons: true,
                children: [
                  _FeaturedButton(
                    label: widget.cancelLabel,
                    // Plain lavender would vanish into the glass.
                    color: Color.lerp(colors.lavender, colors.accent, 0.12),
                    foreground: colors.accent,
                    onPressed: () => _answer(false),
                  ),
                  _FeaturedButton(
                    label: widget.confirmLabel,
                    gradient: destructive
                        ? AppColors.dangerGradient
                        : AppColors.buttonGradient,
                    foreground: Colors.white,
                    onPressed: () => _answer(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A button of the featured dialog. It shrinks a little while pressed.
class _FeaturedButton extends StatelessWidget {
  const _FeaturedButton({
    required this.label,
    required this.foreground,
    required this.onPressed,
    this.color,
    this.gradient,
  });

  final String label;
  final Color foreground;
  final Color? color;
  final Gradient? gradient;
  final VoidCallback onPressed;

  static const _radius = BorderRadius.all(Radius.circular(18));

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    child: PressScale(
      scale: 0.95,
      builder: (context, onHighlight) => DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          gradient: gradient,
          borderRadius: _radius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: _radius,
            onTap: onPressed,
            onHighlightChanged: onHighlight,
            child: Container(
              height: 54,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: AppTypography.style(
                    size: 16,
                    weight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      minimumSize: const Size.fromHeight(50),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: AppTypography.style(size: 15.5, weight: FontWeight.w700),
    ),
    child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
  );
}
