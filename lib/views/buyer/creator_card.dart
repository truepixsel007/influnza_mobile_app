import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_listing.dart';
import '../../widgets/app_art.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/motion.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/social_icon.dart';
import '../../widgets/soft_card.dart';

class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.isSaved, required this.onTap});

  final bool isSaved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: isSaved ? 'Remove from saved' : 'Save creator',
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: context.colors.surface.withValues(alpha: 0.72),
      side: BorderSide(
        color: Colors.white.withValues(
          alpha: 0.45 - 0.3 * context.colors.darkness,
        ),
      ),
    ),
    icon: PopSwitcher(
      child: Icon(
        isSaved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        key: ValueKey(isSaved),
        color: isSaved ? context.colors.accentPink : context.colors.ink,
        size: 20,
      ),
    ),
  );
}

/// A creator in search: picture, rating, reach on each platform and the
/// lowest price. The picture is a 3D character and there is no name, as
/// creators stay masked until the brand has paid.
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

  /// The card's height, which leaves room for large text.
  static double heightOf(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return 262 + (scale - 1).clamp(0.0, 1.0) * 96;
  }

  static const _pictureRadius = AppRadii.card - 6;

  @override
  Widget build(BuildContext context) => SoftCard(
    onTap: onTap,
    padding: const EdgeInsets.all(6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _picture(context)),
        Padding(
          padding: const EdgeInsets.fromLTRB(7, 9, 7, 6),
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
                  Icon(
                    Icons.verified_rounded,
                    size: 15,
                    color: Color.lerp(
                      AppColors.primary,
                      context.colors.accent,
                      context.colors.darkness,
                    ),
                    semanticLabel: 'Verified',
                  ),
                ],
              ),
              const SizedBox(height: 7),
              _Reach(creator),
              const SizedBox(height: 9),
              _Price(creator.startingPricePaise),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _picture(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CreatorPortraitHero(
        creatorId: creator.id,
        avatar: creator.avatar,
        radius: _pictureRadius,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_pictureRadius),
          child: CharacterPortrait(creator.avatar),
        ),
      ),
      // Lets the white labels read over any picture.
      const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(_pictureRadius)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.52, 1],
              colors: [Color(0x0027104F), Color(0xB827104F)],
            ),
          ),
        ),
      ),
      Positioned(
        left: 9,
        right: 9,
        bottom: 8,
        child: Row(
          children: [
            _Rating(creator.rating),
            const SizedBox(width: 6),
            if (creator.city.isNotEmpty)
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        creator.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      if (creator.niche case final niche?)
        Positioned(
          top: 8,
          left: 8,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: nicheVisual(niche).$2.colors,
              ),
            ),
            child: Icon(nicheVisual(niche).$1, size: 16, color: Colors.white),
          ),
        ),
      Positioned(
        top: 0,
        right: 0,
        child: SaveButton(isSaved: isSaved, onTap: onToggleSaved),
      ),
    ],
  );
}

/// Star and score, or "New" before the first review.
class _Rating extends StatelessWidget {
  const _Rating(this.rating);

  final double? rating;

  static const _ink = Color(0xFF27104F);

  @override
  Widget build(BuildContext context) {
    final rating = this.rating;
    final style = context.text.labelMedium?.copyWith(color: _ink);
    return Semantics(
      label: rating == null
          ? 'No reviews yet'
          : 'Rated ${ratingLabel(rating)} out of 5',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 2, 8, 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              rating == null ? Icons.auto_awesome_rounded : Icons.star_rounded,
              size: 14,
              color: const Color(0xFFF59E0B),
            ),
            const SizedBox(width: 3),
            Text(
              rating == null ? 'New' : ratingLabel(rating),
              style: style?.weight(FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

/// Followers on each platform beside its logo, then the engagement rate.
class _Reach extends StatelessWidget {
  const _Reach(this.creator);

  final CreatorListing creator;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget chip(Color color, List<Widget> children) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
    final style = context.text.labelSmall?.weight(FontWeight.w700);
    // Shrinks a little on the narrowest phones, so nothing is cut off.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          for (final (i, account) in creator.socials.entries.indexed) ...[
            if (i > 0) const SizedBox(width: 5),
            Semantics(
              label:
                  '${compactCount(account.value)} followers on '
                  '${account.key.label}',
              excludeSemantics: true,
              child: chip(colors.pinkSoft, [
                SocialIcon(account.key, size: 14),
                const SizedBox(width: 5),
                Text(
                  compactCount(account.value),
                  style: style?.copyWith(color: colors.ink),
                ),
              ]),
            ),
          ],
          if (creator.engagementRate case final rate?) ...[
            const SizedBox(width: 5),
            Semantics(
              label: '${rate.toStringAsFixed(1)}% engagement',
              excludeSemantics: true,
              child: chip(colors.successSoft, [
                Icon(
                  Icons.trending_up_rounded,
                  size: 14,
                  color: colors.success,
                ),
                const SizedBox(width: 3),
                Text(
                  '${rate.toStringAsFixed(1)}%',
                  style: style?.copyWith(color: colors.success),
                ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _Price extends StatelessWidget {
  const _Price(this.paise);

  final int? paise;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                if (paise != null)
                  TextSpan(
                    text: 'From ',
                    style: context.text.labelSmall.muted(context),
                  ),
                TextSpan(
                  text: paise == null ? 'See services' : money(paise!),
                  style: context.text.titleMedium
                      ?.copyWith(color: context.colors.accent)
                      .weight(FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(width: 6),
      Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.buttonGradient,
        ),
        child: const Icon(
          Icons.arrow_forward_rounded,
          size: 15,
          color: Colors.white,
        ),
      ),
    ],
  );
}

/// A [CreatorCard] that is still loading.
class CreatorCardBone extends StatelessWidget {
  const CreatorCardBone({super.key});

  @override
  Widget build(BuildContext context) => const SoftCard(
    padding: EdgeInsets.all(6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Bone(height: null, radius: AppRadii.card - 6)),
        Padding(
          padding: EdgeInsets.fromLTRB(7, 12, 7, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Bone(share: 0.78, height: 13),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: Bone(height: 20, radius: 10)),
                  SizedBox(width: 6),
                  Expanded(child: Bone(height: 20, radius: 10)),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Bone(share: 0.8, height: 15)),
                  Bone.circle(26),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The grid of search results, with [CreatorCard]s or their placeholders.
class CreatorGrid extends StatelessWidget {
  const CreatorGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  /// Placeholders for the first results.
  static const loading = Skeleton(
    child: CreatorGrid(itemCount: 6, itemBuilder: _bone),
  );

  static Widget _bone(BuildContext _, int _) => const CreatorCardBone();

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    padding: EdgeInsets.zero,
    physics: const NeverScrollableScrollPhysics(),
    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 220,
      mainAxisExtent: CreatorCard.heightOf(context),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
    ),
    itemCount: itemCount,
    itemBuilder: itemBuilder,
  );
}
