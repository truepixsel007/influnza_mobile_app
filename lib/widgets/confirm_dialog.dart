import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_typography.dart';
import 'glass_sheet.dart';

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
      ),
    ) ??
    false;

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({
    required this.icon,
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.destructive,
  });

  final IconData icon;
  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final accent = destructive ? context.colors.error : context.colors.accent;
    final soft = destructive
        ? context.colors.errorSoft
        : context.colors.lavender;
    return GlassDialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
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
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: soft,
                  ),
                  child: Icon(icon, size: 28, color: accent),
                ),
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _DialogButton(
                      label: cancelLabel,
                      background: context.colors.lavender,
                      foreground: context.colors.accent,
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DialogButton(
                      label: confirmLabel,
                      background: destructive
                          ? AppColors.errorDeep
                          : AppColors.primaryDeep,
                      foreground: Colors.white,
                      onPressed: () => Navigator.pop(context, true),
                    ),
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
