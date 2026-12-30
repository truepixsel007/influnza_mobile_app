import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/app_scope.dart';
import '../../models/app_notification.dart';
import '../../models/catalog.dart';
import '../../models/order.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/campaign.dart';
import '../../models/creator_listing.dart';
import '../../viewmodels/buyer_campaigns_view_model.dart';
import '../../viewmodels/buyer_view_model.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/hero_carousel.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/section_header.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import 'buyer_campaigns_view.dart';
import 'creator_card.dart';
import 'requirement_widgets.dart';

class BuyerDashboardView extends StatelessWidget {
  const BuyerDashboardView({
    super.key,
    required this.sectionTabs,
    required this.viewModel,
    required this.campaigns,
    required this.onPost,
    required this.onOpenCampaign,
    required this.onOpenSection,
    required this.onOpenOrder,
    required this.onOpenNotification,
    required this.onRefresh,
    required this.onSearch,
    required this.onOpenCreator,
    required this.onOpenProfile,
  });

  /// Switches between this and the feed.
  final Widget sectionTabs;
  final BuyerViewModel viewModel;
  final BuyerCampaignsViewModel campaigns;
  final ValueChanged<ServiceCategory?> onPost;
  final ValueChanged<Campaign> onOpenCampaign;
  final ValueChanged<CampaignSection> onOpenSection;
  final ValueChanged<Order> onOpenOrder;
  final ValueChanged<AppNotification> onOpenNotification;
  final Future<void> Function() onRefresh;

  /// Opens search, limited to a niche when one is given.
  final ValueChanged<Niche?> onSearch;
  final ValueChanged<CreatorListing> onOpenCreator;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final signedIn = deps.session.isSignedIn;
    final latest = campaigns.campaigns.firstOrNull;
    final pending = latest == null ? 0 : campaigns.pendingFor(latest.id);
    final order = signedIn
        ? viewModel.orders.where((o) => !o.status.isClosed).firstOrNull
        : null;
    return TabPage(
      onRefresh: onRefresh,
      children: [
        HomeHeader(
          tagline: AppStrings.buyerTagline,
          avatar: deps.session.user == null
              ? CreatorAvatar.curls
              : CreatorAvatar.forId(deps.session.user!.id),
          notifications: signedIn ? deps.notifications : null,
          onOpenNotification: onOpenNotification,
          onAvatarTap: onOpenProfile,
        ),
        const SizedBox(height: 12),
        sectionTabs,
        const SizedBox(height: 12),
        CreatorSearchBox(onTap: () => onSearch(null)),
        const SizedBox(height: 12),
        HeroCarousel(
          slides: [
            HeroSlide(
              title: 'Find your perfect creator',
              subtitle: 'Verified reach, clear prices',
              actionLabel: 'Explore creators',
              onAction: () => onSearch(null),
              asset: AppAssets.creatorCamera,
            ),
            HeroSlide(
              title: 'Let creators come to you',
              subtitle: 'Post what you need, pick from applicants',
              actionLabel: 'Post requirement',
              onAction: () => onPost(null),
              asset: AppAssets.creatorCelebration,
            ),
            HeroSlide(
              title: 'One cart, many creators',
              subtitle: 'Book several creators in one checkout',
              actionLabel: 'Build a campaign',
              onAction: () => onSearch(null),
              asset: AppAssets.creatorLaptop,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _NicheTiles(viewModel.niches.take(5).toList(), onSearch: onSearch),
        SectionHeader('Top creators', onAction: () => onSearch(null)),
        if (viewModel.topCreators.isEmpty)
          const EmptyNote(
            'No creators are listed yet. Check back soon.',
            icon: Icons.group_rounded,
          )
        else
        SizedBox(
          height: CreatorCard.heightOf(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: viewModel.topCreators.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final creator = viewModel.topCreators[index];
              return SizedBox(
                width: 172,
                child: CreatorCard(
                  creator: creator,
                  isSaved: viewModel.isSaved(creator.id),
                  onTap: () => onOpenCreator(creator),
                  onToggleSaved: () => viewModel.toggleSaved(creator.id),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        RequirementComposer(categories: viewModel.categories, onPost: onPost),
        const SizedBox(height: 12),
        if (latest != null || order != null) ...[
          MenuCard([
            if (latest != null)
              MenuItem(
                Icons.campaign_rounded,
                IconTone.orange,
                latest.title,
                () => onOpenCampaign(latest),
                detail: latest.status != CampaignStatus.open
                    ? latest.status.label
                    : pending > 0
                    ? '$pending new '
                          '${pending == 1 ? 'application' : 'applications'}'
                    : applicantsLabel(latest) ?? latest.status.label,
              ),
            if (order != null)
              MenuItem(
                Icons.shopping_bag_rounded,
                IconTone.blue,
                order.campaignTitle ?? order.serviceTitle,
                () => onOpenOrder(order),
                detail: order.brandNextStep,
              ),
          ]),
          const SizedBox(height: 12),
        ],
        const NoticeBanner(
          'Your money is held until you approve the live post.',
          icon: Icons.shield_rounded,
          tone: PillTone.green,
        ),
      ],
    );
  }
}

/// Opens search.
class CreatorSearchBox extends StatelessWidget {
  const CreatorSearchBox({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SoftCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        Icon(Icons.search_rounded, color: context.colors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Search creators by niche or city',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium.muted(context),
          ),
        ),
        Icon(Icons.tune_rounded, color: context.colors.accent),
      ],
    ),
  );
}

/// The brand's home while the catalog and creators load.
class BuyerDashboardSkeleton extends StatelessWidget {
  const BuyerDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => HomeSkeleton(
    children: [
      const Bone(height: 50, radius: AppRadii.card),
      const SizedBox(height: 12),
      const HeroBone(),
      const SizedBox(height: 12),
      const ActionTileBones(count: 5, gap: 8),
      const SizedBox(height: 22),
      const Bone(share: 0.36, height: 18),
      const SizedBox(height: 14),
      SizedBox(
        height: CreatorCard.heightOf(context),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          clipBehavior: Clip.none,
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, _) =>
              const SizedBox(width: 172, child: CreatorCardBone()),
        ),
      ),
    ],
  );
}

/// Shortcuts to the niches, all in view where they fit. Where they would be
/// too narrow to read, they keep their size and scroll sideways.
class _NicheTiles extends StatelessWidget {
  const _NicheTiles(this.niches, {required this.onSearch});

  final List<Niche> niches;
  final ValueChanged<Niche?> onSearch;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final share = (width - _gap * (niches.length - 1)) / niches.length;
      final least = MediaQuery.textScalerOf(context).scale(62);
      final fits = share >= least;
      // Leaves the last tile half in view, to show that the row scrolls.
      final shown = ((width + _gap) / (least + _gap)).floor() - 0.5;
      final tile = fits ? share : width / shown - _gap;
      final row = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, niche) in niches.indexed) ...[
              if (i > 0) const SizedBox(width: _gap),
              SizedBox(width: tile, child: _tile(niche)),
            ],
          ],
        ),
      );
      return fits
          ? row
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: row,
            );
    },
  );

  Widget _tile(Niche niche) {
    final (icon, tone) = nicheVisual(niche);
    return ActionTile(
      label: niche.label,
      icon: icon,
      tone: tone,
      onTap: () => onSearch(niche),
    );
  }
}
