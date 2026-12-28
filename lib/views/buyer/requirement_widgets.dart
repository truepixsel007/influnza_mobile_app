import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/campaign.dart';
import '../../models/catalog.dart';
import '../../models/creator_listing.dart';
import '../../models/service_offering.dart';
import '../../widgets/app_art.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/soft_card.dart';

/// "Start a post" box. A shortcut opens the form with that service type
/// picked.
class RequirementComposer extends StatelessWidget {
  const RequirementComposer({
    super.key,
    required this.categories,
    required this.onPost,
  });

  /// Service types from the catalog; the first three become shortcuts.
  final List<ServiceCategory> categories;
  final ValueChanged<ServiceCategory?> onPost;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
    child: Column(
      children: [
        Row(
          children: [
            const CharacterAvatar(CreatorAvatar.curls, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => onPost(null),
                  child: Ink(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.field,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: context.colors.outline),
                    ),
                    child: Text(
                      'Post a requirement',
                      style: context.text.titleSmall.muted(context),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Row(
          children: [
            for (final category in categories.take(3))
              if (ServiceType.fromSlug(category.slug) case final type)
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      foregroundColor: context.colors.ink,
                      textStyle: context.text.labelLarge,
                    ),
                    onPressed: () => onPost(category),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          serviceVisual(type).$1,
                          size: 19,
                          color: serviceVisual(type).$2.colors.last,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            // The row is too narrow for "Instagram" three times.
                            category.name.replaceFirst('Instagram ', ''),
                            semanticsLabel: category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ],
    ),
  );
}

/// The buyer's own post, with how many applications still need an answer.
class PostedRequirementCard extends StatelessWidget {
  const PostedRequirementCard({
    super.key,
    required this.campaign,
    required this.pending,
    required this.onTap,
  });

  final Campaign campaign;
  final int pending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CampaignCard(
    campaign: campaign,
    onTap: onTap,
    trailing: CampaignStatusPill(campaign),
    action: pending > 0
        ? GradientButton(
            label: 'Review $pending new',
            compact: true,
            onPressed: onTap,
          )
        : Icon(Icons.chevron_right_rounded, color: context.colors.muted),
  );
}
