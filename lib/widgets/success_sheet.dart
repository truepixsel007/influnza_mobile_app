import 'package:flutter/material.dart';

import '../core/constants/app_assets.dart';
import '../core/theme/app_theme.dart';
import 'app_art.dart';
import 'gradient_button.dart';

/// Confirms that something was sent or published.
Future<void> showSuccessSheet(
  BuildContext context, {
  required String title,
  required String message,
  String actionLabel = 'Done',
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (sheetContext) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
    child: Column(
      children: [
        const ArtImage(AppAssets.creatorCelebration, height: 200),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: sheetContext.text.headlineSmall,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: sheetContext.text.bodyMedium.muted,
        ),
        const SizedBox(height: 22),
        GradientButton(
          label: actionLabel,
          onPressed: () => Navigator.pop(sheetContext),
        ),
      ],
    ),
  ),
);
