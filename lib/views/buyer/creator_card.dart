import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_listing.dart';
import '../../widgets/app_art.dart';
import '../../widgets/social_icon.dart';
import '../../widgets/soft_card.dart';
import 'creator_profile_tabs.dart';

class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.isSaved, required this.onTap});

  final bool isSaved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: isSaved ? 'Remove from saved' : 'Save creator',
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.85),
    ),
    icon: Icon(
      isSaved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      color: isSaved ? AppColors.pinkDeep : AppColors.ink,
      size: 20,
    ),
  );
}

/// Masked creator card: a 3D avatar with reach, platforms and price.
class CreatorCard extends StatelessWidget {
  const CreatorCard({
    super.key,
    required this.creator,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSaved,
  });

  final CreatorListing creator;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) => SoftCard(
    onTap: onTap,
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              CharacterPortrait(creator.avatar),
              if (creator.rating case final rating?)
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(6, 2, 8, 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: RatingLabel(rating),
                  ),
                ),
              Positioned(
                top: 4,
                right: 4,
                child: SaveButton(isSaved: isSaved, onTap: onToggleSaved),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      creator.maskedName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium?.copyWith(fontSize: 14),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.verified_rounded,
                    size: 15,
                    color: AppColors.primary,
                    semanticLabel: 'Verified',
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                [
                  compactCount(creator.followers),
                  if (creator.city.isNotEmpty) creator.city,
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall.muted,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  SocialIconRow(creator.socials.keys),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        creator.startingPricePaise == null
                            ? 'See services'
                            : 'From ${money(creator.startingPricePaise!)}',
                        style: context.text.labelMedium
                            ?.copyWith(color: AppColors.primaryDeep)
                            .weight(FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
