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
import '../../widgets/hero_carousel.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/section_header.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import 'buyer_campaigns_view.dart';
import 'creator_card.dart';
import 'requirement_widgets.dart';

class BuyerDashboardView extends StatelessWidget {
  const BuyerDashboardView({
    super.key,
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
    final textScale = MediaQuery.textScalerOf(context).scale(1);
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
        SoftCard(
          onTap: () => onSearch(null),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: AppColors.primaryDeep),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Search creators by niche or city',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium.muted,
                ),
              ),
              const Icon(Icons.tune_rounded, color: AppColors.primaryDeep),
            ],
          ),
        ),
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
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, niche) in viewModel.niches.take(5).indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final (icon, tone) = nicheVisual(niche);
                      return ActionTile(
                        label: niche.label,
                        icon: icon,
                        tone: tone,
                        onTap: () => onSearch(niche),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
        SectionHeader('Top creators', onAction: () => onSearch(null)),
        if (viewModel.topCreators.isEmpty)
          SoftCard(
            onTap: () => onSearch(null),
            child: Text(
              'No creators are listed yet. Check back soon.',
              style: context.text.bodyMedium.muted,
            ),
          )
        else
        SizedBox(
          height: 204 + (textScale - 1).clamp(0.0, 1.0) * 70,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: viewModel.topCreators.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final creator = viewModel.topCreators[index];
              return SizedBox(
                width: 160,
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
                    : applicantCount(latest.applicants),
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
