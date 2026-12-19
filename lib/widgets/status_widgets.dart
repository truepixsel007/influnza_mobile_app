import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_typography.dart';
import 'app_art.dart';
import 'gradient_button.dart';

enum PillTone {
  purple(AppColors.primaryDeep, AppColors.lavender),
  pink(Color(0xFFB01E63), AppColors.pinkSoft),
  green(AppColors.success, AppColors.successSoft),
  amber(AppColors.warning, AppColors.warningSoft),
  red(AppColors.error, AppColors.errorSoft);

  const PillTone(this.foreground, this.background);

  final Color foreground;
  final Color background;
}

class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.tone = PillTone.purple,
    this.icon,
  });

  final String label;
  final PillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: tone.foreground),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelMedium
                ?.copyWith(color: tone.foreground, fontSize: 11.5)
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
        color: tone.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: tone.foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: context.text.bodyMedium
                  ?.copyWith(color: tone.foreground, fontSize: 13)
                  .weight(FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    required this.asset,
    this.visibleWidth = 1,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String asset;

  /// Share of the artwork's width to show, from the left. Used to leave out
  /// the text and button painted into some of the source images.
  final double visibleWidth;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      children: [
        ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: visibleWidth,
            child: ArtImage(asset, height: 170),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.text.titleLarge,
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium.muted,
          ),
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: 14),
          GradientButton(
            label: actionLabel!,
            onPressed: onAction,
            compact: true,
          ),
        ],
      ],
    ),
  );
}

/// Loading and failure states shared by the Creator and Buyer shells.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(semanticsLabel: 'Loading'));
}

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
          const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.muted),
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
            style: context.text.bodyMedium.muted,
          ),
          const SizedBox(height: 18),
          GradientButton(label: 'Try again', onPressed: onRetry, compact: true),
        ],
      ),
    ),
  );
}
