import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_typography.dart';
import 'motion.dart';

/// Outlined button that matches a [GradientButton] with a height of 44.
final compactOutlined = OutlinedButton.styleFrom(
  minimumSize: const Size(64, 44),
);

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.isLoading = false,
    this.compact = false,
    this.height = 56,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final IconData? trailingIcon;
  final bool isLoading;

  /// Compact buttons size to their label; others fill the width.
  final bool compact;

  /// Least height of a full-width button.
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null && !isLoading,
      label: isLoading ? '$label, in progress' : null,
      child: PressScale(scale: compact ? 0.94 : 0.97, builder: _button),
    );
  }

  Widget _button(BuildContext context, ValueChanged<bool> onHighlight) {
    final enabled = onPressed != null || isLoading;
    final foreground = enabled ? Colors.white : context.colors.muted;
    final radius = BorderRadius.circular(compact ? 24 : 20);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: compact ? null : double.infinity,
      decoration: BoxDecoration(
        gradient: enabled ? AppColors.buttonGradient : null,
        color: enabled ? null : context.colors.disabled,
        borderRadius: radius,
        boxShadow: enabled ? AppShadows.button : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: isLoading ? null : onPressed,
          onHighlightChanged: onHighlight,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 44 : height),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 16 : 22,
                vertical: 8,
              ),
              child: Row(
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  else ...[
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: AppTypography.style(
                            color: foreground,
                            size: compact ? 13.5 : 16.5,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 8),
                      Icon(
                        trailingIcon,
                        color: foreground,
                        size: compact ? 17 : 20,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
