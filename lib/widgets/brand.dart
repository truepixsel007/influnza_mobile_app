import 'package:flutter/material.dart';

import '../core/constants/app_assets.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_typography.dart';
import 'app_art.dart';

/// The logo glyph, scaled up to trim the empty margin in the source file.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipRect(
      child: Transform.scale(
        scale: 1.75,
        child: ArtImage(AppAssets.logo, height: size),
      ),
    ),
  );
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, required this.tagline, this.markSize = 44});

  final String tagline;
  final double markSize;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${AppStrings.brand}. $tagline',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: markSize),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  const TextSpan(
                    children: [
                      TextSpan(text: 'INFLUN'),
                      TextSpan(
                        text: 'Z',
                        style: TextStyle(color: AppColors.primary),
                      ),
                      TextSpan(text: 'A'),
                    ],
                  ),
                  style: context.text.titleLarge
                      ?.copyWith(letterSpacing: 0.4)
                      .weight(FontWeight.w800),
                ),
              ),
              Text(
                tagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall.muted(context).copyWith(fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
