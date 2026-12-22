import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'glass_panel.dart';
import 'motion.dart';

/// Rounded glass card. See [GlassPanel].
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadii.card,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Tints the glass, which is clear without it.
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return _panel(null);
    return Semantics(
      container: true,
      button: true,
      child: PressScale(builder: (context, onPressed) => _panel(onPressed)),
    );
  }

  Widget _panel(ValueChanged<bool>? onPressed) {
    final shape = BorderRadius.circular(radius);
    return GlassPanel(
      borderRadius: shape,
      color: color,
      borderColor: borderColor,
      child: Material(
        type: MaterialType.transparency,
        shape: RoundedRectangleBorder(borderRadius: shape),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onHighlightChanged: onPressed,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
