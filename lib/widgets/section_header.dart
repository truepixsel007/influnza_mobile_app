import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.actionLabel = 'See all',
    this.actionIcon,
    this.onAction,
  });

  final String title;
  final String actionLabel;

  /// Shown before the label, in place of the arrow after it.
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 2),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: context.text.titleLarge),
          ),
        ),
        if (onAction != null)
          TextButton(
            onPressed: onAction,
            // Ends close to the edge of the card below.
            style: actionIcon == null
                ? null
                : TextButton.styleFrom(
                    padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
                  ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (actionIcon != null) ...[
                  Icon(actionIcon, size: 18),
                  const SizedBox(width: 4),
                ],
                Text(actionLabel),
                if (actionIcon == null) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ],
            ),
          )
        else
          const SizedBox(height: 42),
      ],
    ),
  );
}
