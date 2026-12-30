import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// A small pill button in soft purple, for a second action on a card.
ButtonStyle tonalButton(BuildContext context) => TextButton.styleFrom(
  backgroundColor: context.colors.lavender,
  foregroundColor: context.colors.accent,
  minimumSize: const Size(0, 40),
  padding: const EdgeInsets.symmetric(horizontal: 14),
  shape: const StadiumBorder(),
  textStyle: AppTypography.style(size: 13, weight: FontWeight.w700),
);

/// One action shown straight in an app bar, instead of inside a "⋮" menu.
class AppBarAction {
  const AppBarAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.destructive = false,
  });

  /// Short and specific, such as "Edit campaign". Read by screen readers,
  /// shown as the tooltip on a long press, and shown beside the icon where
  /// the bar has room.
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  /// Ends or removes something; drawn in the error colour.
  final bool destructive;
}

/// The trailing actions of an app bar, each a round tinted button. On wide
/// screens each also shows its label; on phones the label is the tooltip,
/// so a centred title keeps its room.
///
/// Use as `AppBar(actions: [AppBarActions([...])])`.
class AppBarActions extends StatelessWidget {
  const AppBarActions(this.actions, {super.key});

  final List<AppBarAction> actions;

  /// From this screen width, buttons show their labels.
  static const labelsFrom = 600.0;

  @override
  Widget build(BuildContext context) {
    final labelled = MediaQuery.sizeOf(context).width >= labelsFrom;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, action) in actions.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            _ActionButton(action, labelled: labelled),
          ],
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(this.action, {required this.labelled});

  final AppBarAction action;
  final bool labelled;

  @override
  Widget build(BuildContext context) {
    final color = action.destructive ? context.colors.error : context.colors.accent;
    final background = action.destructive
        ? context.colors.errorSoft
        : context.colors.lavender;
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? background.withValues(alpha: 0.5)
            : background,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? color.withValues(alpha: 0.4)
            : color,
      ),
      overlayColor: WidgetStatePropertyAll(color.withValues(alpha: 0.1)),
      side: WidgetStatePropertyAll(
        BorderSide(color: context.colors.frame.withValues(alpha: 0.9)),
      ),
    );
    if (!labelled) {
      return IconButton(
        tooltip: action.label,
        onPressed: action.onPressed,
        style: style,
        icon: Icon(action.icon, size: 21),
      );
    }
    return Tooltip(
      message: action.label,
      excludeFromSemantics: true,
      child: TextButton.icon(
        onPressed: action.onPressed,
        style: style.copyWith(
          minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 14),
          ),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          textStyle: WidgetStatePropertyAll(
            AppTypography.style(size: 14, weight: FontWeight.w700),
          ),
        ),
        icon: Icon(action.icon, size: 19),
        label: Text(action.label),
      ),
    );
  }
}
