import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_details.dart';
import '../../models/feed.dart';
import '../../viewmodels/feed_view_model.dart';
import '../../widgets/adaptive_rows.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import '../buyer/creator_card.dart';
import 'feed_view.dart';

/// A creator and their recent posts in the brand's feed, as the API has them.
class CreatorPostCard extends StatelessWidget {
  const CreatorPostCard({
    super.key,
    required this.post,
    required this.viewModel,
    required this.isFavourite,
    required this.onToggleFavourite,
    required this.onOpen,
  });

  final CreatorPost post;
  final FeedViewModel viewModel;

  /// The favourites kept on this phone, used while the API has no saves.
  final bool isFavourite;
  final VoidCallback onToggleFavourite;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final creator = post.creator;
    final price = creator.startingPricePaise;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        onTap: onOpen,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                BrandMonogram(creator.displayName, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              creator.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: context.colors.accent,
                            semanticLabel: 'Verified',
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        [
                          if (creator.location.isNotEmpty) creator.location,
                          '${compactCount(creator.followers)} followers',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall.muted(context),
                      ),
                    ],
                  ),
                ),
                if (viewModel.isSocial)
                  FollowButton(post: post, viewModel: viewModel)
                else
                  SaveButton(isSaved: isFavourite, onTap: onToggleFavourite),
              ],
            ),
            if (creator.bio.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                creator.bio,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyMedium,
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final niche in creator.niches.take(3))
                  StatusPill(niche.label),
                if (creator.engagementRate case final rate?)
                  StatusPill(
                    '${rate.toStringAsFixed(2)}% engagement',
                    tone: PillTone.green,
                  ),
                if (creator.rating case final rating?)
                  StatusPill(
                    '${ratingLabel(rating)} (${creator.reviewCount})',
                    tone: PillTone.amber,
                    icon: Icons.star_rounded,
                  ),
              ],
            ),
            if (post.media.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(188),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: post.media.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, index) => SizedBox(
                    width: 168,
                    child: _PostTile(post.media[index], index: index),
                  ),
                ),
              ),
            ],
            if (viewModel.isSocial) ...[
              const SizedBox(height: 4),
              FeedActions(post: post, viewModel: viewModel),
            ] else
              const SizedBox(height: 10),
            TrailingRow(
              gap: 10,
              trailing: GradientButton(
                label: 'View profile',
                compact: true,
                onPressed: onOpen,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    price == null ? 'Ask for a price' : 'From ${money(price)}',
                    style: context.text.titleMedium?.copyWith(
                      color: context.colors.accent,
                    ),
                  ),
                  if (creator.serviceNames.isNotEmpty)
                    Text(
                      creator.serviceNames.join(', '),
                      style: context.text.bodySmall.muted(context),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One Instagram post: its picture, or a colour while the API has none, under
/// its kind, caption and numbers.
class _PostTile extends StatelessWidget {
  const _PostTile(this.item, {required this.index});

  final PortfolioItem item;
  final int index;

  static const _colours = [
    [Color(0xFFF4511E), Color(0xFFE91E63), Color(0xFF9C27B0)],
    [Color(0xFF6D28D9), Color(0xFFA21CAF), Color(0xFFDB2777)],
    [Color(0xFF1D4ED8), Color(0xFF4F46E5), Color(0xFF7C3AED)],
  ];

  @override
  Widget build(BuildContext context) {
    final white = context.text.labelMedium?.copyWith(color: Colors.white);
    return MergeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _colours[index % _colours.length],
                ),
              ),
            ),
            if (item.imageUrl case final url?)
              Image.network(
                url,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.35, 1],
                  colors: [Color(0x00000000), Color(0x8C000000)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(item.title, style: white),
                  ),
                  if (item.caption.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      item.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite_border_rounded,
                        size: 16,
                        color: Colors.white,
                        semanticLabel: 'Likes',
                      ),
                      const SizedBox(width: 4),
                      Text(compactCount(item.likes), style: white),
                      const SizedBox(width: 12),
                      const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 15,
                        color: Colors.white,
                        semanticLabel: 'Comments',
                      ),
                      const SizedBox(width: 4),
                      Text(compactCount(item.comments), style: white),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
