import 'package:flutter/material.dart';

import '../core/network/api_logger.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_typography.dart';
import 'glossy_icon.dart';
import 'gradient_button.dart';

enum PillTone {
  purple,
  pink,
  green,
  amber,
  red;

  Color foreground(AppPalette colors) => switch (this) {
    purple => colors.accent,
    pink => colors.accentPink,
    green => colors.success,
    amber => colors.warning,
    red => colors.error,
  };

  Color background(AppPalette colors) => switch (this) {
    purple => colors.lavender,
    pink => colors.pinkSoft,
    green => colors.successSoft,
    amber => colors.warningSoft,
    red => colors.errorSoft,
  };
}

class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.tone = PillTone.purple,
    this.icon,
    this.dense = false,
  });

  final String label;
  final PillTone tone;
  final IconData? icon;

  /// Narrower, for several in a row.
  final bool dense;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: 5),
    decoration: BoxDecoration(
      color: tone.background(context.colors),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: tone.foreground(context.colors)),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelMedium
                ?.copyWith(color: tone.foreground(context.colors), fontSize: 11.5)
                .weight(FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

/// Inline message for errors, successes and demo notes.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner(
    this.message, {
    super.key,
    required this.icon,
    this.tone = PillTone.purple,
  });

  final String message;
  final IconData icon;
  final PillTone tone;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tone.background(context.colors),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: tone.foreground(context.colors)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: context.text.bodyMedium
                  ?.copyWith(color: tone.foreground(context.colors), fontSize: 13)
                  .weight(FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Failure state shared by every page that loads.
class LoadFailedView extends StatelessWidget {
  const LoadFailedView({
    super.key,
    required this.onRetry,
    this.title = 'Couldn’t load your data',
    this.message,
  });

  final VoidCallback onRetry;
  final String title;

  /// Why it failed, from the API. Defaults to a connection hint.
  final String? message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GlossyIcon(Icons.cloud_off_rounded, tone: IconTone.pink, size: 64),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.text.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            message ?? 'Check your connection and try again.',
            textAlign: TextAlign.center,
            style: context.text.bodyMedium.muted(context),
          ),
          const SizedBox(height: 18),
          GradientButton(
            label: 'Try again',
            onPressed: ApiLogger.screens.onRetry(onRetry),
            compact: true,
          ),
        ],
      ),
    ),
  );
}
