import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_details.dart';
import '../../models/creator_listing.dart';
import '../../widgets/app_art.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/soft_card.dart';

/// Star with a score, e.g. beside a name.
class RatingLabel extends StatelessWidget {
  const RatingLabel(this.rating, {super.key});

  final double rating;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Rated ${ratingLabel(rating)} out of 5',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 17, color: Color(0xFFF59E0B)),
        const SizedBox(width: 2),
        Text(ratingLabel(rating), style: context.text.labelLarge),
      ],
    ),
  );
}

/// Past work as tall thumbnails, three to a row.
class PortfolioGrid extends StatelessWidget {
  const PortfolioGrid(this.items, {super.key});

  final List<PortfolioItem> items;

  @override
  Widget build(BuildContext context) => items.isEmpty
      ? const EmptyNote(
          'Recent posts appear here once the creator’s Instagram is connected.',
          icon: Icons.photo_library_rounded,
          tone: IconTone.blue,
        )
      : GridView.builder(
    shrinkWrap: true,
    padding: EdgeInsets.zero,
    physics: const NeverScrollableScrollPhysics(),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      childAspectRatio: 0.72,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
    ),
    itemCount: items.length,
    itemBuilder: (context, index) => _PortfolioTile(items[index]),
  );
}

class _PortfolioTile extends StatelessWidget {
  const _PortfolioTile(this.item);

  final PortfolioItem item;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CharacterPortrait(item.art),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.4, 1],
                colors: [Color(0x003B0F7A), Color(0xE63B0F7A)],
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Icon(
              serviceVisual(item.type).$1,
              size: 20,
              color: Colors.white,
              semanticLabel: item.type.label,
              shadows: const [Shadow(color: Color(0x803B0F7A), blurRadius: 6)],
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                Text(
                  item.views != null
                      ? '${compactCount(item.views!)} views'
                      : '${compactCount(item.likes)} likes',
                  style: context.text.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ReviewList extends StatelessWidget {
  const ReviewList(this.page, {super.key});

  final ReviewPage page;

  @override
  Widget build(BuildContext context) => page.reviews.isEmpty
      ? const EmptyNote(
          'No reviews yet. Brands can leave one once a booking is complete.',
          icon: Icons.star_rounded,
          tone: IconTone.orange,
        )
      : SoftCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    child: Column(
      children: [
        if (page.average != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                RatingLabel(page.average!),
                const SizedBox(width: 8),
                Text(
                  '${page.count} ${page.count == 1 ? 'review' : 'reviews'}',
                  style: context.text.bodySmall.muted(context),
                ),
              ],
            ),
          ),
          const Divider(),
        ],
        for (final (i, review) in page.reviews.indexed) ...[
          if (i > 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandMonogram(review.brand, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              review.brand,
                              style: context.text.titleMedium,
                            ),
                          ),
                          _Stars(review.rating),
                        ],
                      ),
                      const SizedBox(height: 2),
                      if (review.text.isNotEmpty)
                        Text(review.text, style: context.text.bodyMedium),
                      const SizedBox(height: 2),
                      Text(
                        timeAgo(review.date),
                        style: context.text.bodySmall.muted(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class _Stars extends StatelessWidget {
  const _Stars(this.rating);

  final int rating;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating out of 5 stars',
    child: Row(
      children: [
        for (var star = 1; star <= 5; star++)
          Icon(
            Icons.star_rounded,
            size: 16,
            color: star <= rating
                ? const Color(0xFFF59E0B)
                : context.colors.disabled,
          ),
      ],
    ),
  );
}

class AboutCard extends StatelessWidget {
  const AboutCard({super.key, required this.creator, required this.details});

  final CreatorListing creator;
  final CreatorDetails details;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    child: Column(
      children: [
        _row(context, 'Followers', compactCount(creator.followers)),
        if (creator.engagementRate != null)
          _row(
            context,
            'Engagement rate',
            '${creator.engagementRate!.toStringAsFixed(1)}%',
          ),
        if (creator.averageViews != null)
          _row(context, 'Average views', compactCount(creator.averageViews!)),
        if (creator.location.isNotEmpty) _row(context, 'Location', creator.location),
        if (creator.languages.isNotEmpty)
          _row(context, 'Languages', creator.languages.join(', ')),
        if (creator.dealsCompleted case final completed?)
          _row(context, 'Completed deals', '$completed'),
        if (details.joinedAt != null)
          _row(context, 'Joined', '${details.joinedAt!.year}'),
      ],
    ),
  );

  Widget _row(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(child: Text(label, style: context.text.bodyMedium.muted(context))),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: context.text.titleSmall,
          ),
        ),
      ],
    ),
  );
}
