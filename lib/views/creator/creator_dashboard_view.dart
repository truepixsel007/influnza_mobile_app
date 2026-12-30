import 'package:flutter/material.dart';

import '../../models/app_notification.dart';
import '../../models/creator_profile.dart';
import '../../viewmodels/notifications_view_model.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_listing.dart';
import '../../models/order.dart';
import '../../viewmodels/creator_campaigns_view_model.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/hero_carousel.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/section_header.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/soft_card.dart';
import 'booking_card.dart';
import 'creator_campaign_widgets.dart';
import 'creator_sheets.dart';

class CreatorDashboardView extends StatelessWidget {
  const CreatorDashboardView({
    super.key,
    required this.sectionTabs,
    required this.viewModel,
    required this.campaigns,
    required this.notifications,
    required this.onRefresh,
    required this.onOpenBookings,
    required this.onOpenCampaigns,
    required this.onOpenCampaign,
    required this.onOpenNotification,
    required this.onOpenProfile,
    required this.onSetup,
  });

  /// Switches between this and the feed.
  final Widget sectionTabs;
  final CreatorViewModel viewModel;
  final CreatorCampaignsViewModel campaigns;
  final NotificationsViewModel notifications;
  final Future<void> Function() onRefresh;
  final ValueChanged<BookingTab> onOpenBookings;
  final ValueChanged<CampaignTab> onOpenCampaigns;
  final ValueChanged<String> onOpenCampaign;
  final ValueChanged<AppNotification> onOpenNotification;
  final VoidCallback onOpenProfile;
  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) {
    final profile = viewModel.profile;
    final listed = profile.isListed || profile.status == ProfileStatus.approved;
    final requests = viewModel.requests;
    final suggested = campaigns.suggested;
    final active = viewModel.bookingsIn(BookingTab.active);

    return TabPage(
      onRefresh: onRefresh,
      children: [
        HomeHeader(
          tagline: AppStrings.creatorTagline,
          avatar: CreatorAvatar.forId(profile.id),
          notifications: notifications,
          onOpenNotification: onOpenNotification,
          onAvatarTap: onOpenProfile,
        ),
        const SizedBox(height: 12),
        sectionTabs,
        if (!listed) ...[
          const SizedBox(height: 12),
          CreatorSetupBanner(profile: profile, onTap: onSetup),
        ],
        const SizedBox(height: 12),
        HeroCarousel(
          slides: [
            if (!listed)
              HeroSlide(
                title: 'Grow your influence',
                subtitle: 'Finish your profile and get discovered',
                actionLabel: 'Finish setup',
                onAction: onSetup,
                asset: AppAssets.creatorSelfie,
              ),
            HeroSlide(
              title: 'Find your next campaign',
              subtitle: 'Brands are posting what they need',
              actionLabel: 'See campaigns',
              onAction: () => onOpenCampaigns(CampaignTab.discover),
              asset: AppAssets.creatorCelebration,
            ),
            HeroSlide(
              title: 'Add a new service',
              subtitle: 'Reels, Stories, Posts and combos',
              actionLabel: 'Add service',
              onAction: () => showAddServiceSheet(context, viewModel),
              asset: AppAssets.creatorLaptop,
            ),
          ],
        ),
        const SizedBox(height: 12),
        StatsCard([
          StatItem(
            '${campaigns.sent.length}',
            'Applications',
            Icons.assignment_turned_in_rounded,
            IconTone.purple,
          ),
          StatItem(
            '${viewModel.bookings.length}',
            'Bookings',
            Icons.calendar_month_rounded,
            IconTone.pink,
          ),
          StatItem(
            ratingLabel(profile.rating),
            'Rating',
            Icons.star_rounded,
            IconTone.orange,
          ),
        ]),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, tile) in [
                ActionTile(
                  label: 'Add\nservices',
                  icon: Icons.add_rounded,
                  tone: IconTone.purple,
                  onTap: () => showAddServiceSheet(context, viewModel),
                ),
                ActionTile(
                  label: 'Submit\nreel draft',
                  icon: Icons.send_rounded,
                  tone: IconTone.pink,
                  onTap: () => showSubmitDraftSheet(context, viewModel),
                ),
                ActionTile(
                  label: 'My\nbookings',
                  icon: Icons.bar_chart_rounded,
                  tone: IconTone.blue,
                  badge: requests.length,
                  onTap: () => onOpenBookings(BookingTab.requests),
                ),
                ActionTile(
                  label: 'Find\ncampaigns',
                  icon: Icons.campaign_rounded,
                  tone: IconTone.orange,
                  onTap: () => onOpenCampaigns(CampaignTab.discover),
                ),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: tile),
              ],
            ],
          ),
        ),
        if (requests.isNotEmpty) ...[
          const SizedBox(height: 12),
          BookingRequestBanner(
            requests.first,
            onTap: () => onOpenBookings(BookingTab.requests),
          ),
        ],
        if (suggested.isNotEmpty) ...[
          SectionHeader(
            'Campaigns for you',
            onAction: () => onOpenCampaigns(CampaignTab.discover),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, campaign) in suggested.take(4).indexed) ...[
                    if (i > 0) const SizedBox(width: 12),
                    SizedBox(
                      width: 300,
                      child: FeedCampaignCard(
                        key: ValueKey(campaign.id),
                        campaign: campaign,
                        viewModel: campaigns,
                        onOpen: (campaign) => onOpenCampaign(campaign.id),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (active.isNotEmpty) ...[
          SectionHeader(
            'In progress',
            onAction: () => onOpenBookings(BookingTab.active),
          ),
          BookingCard(order: active.first, viewModel: viewModel),
        ],
      ],
    );
  }
}

/// A booking waiting for an answer, which has a deadline.
class BookingRequestBanner extends StatelessWidget {
  const BookingRequestBanner(this.order, {super.key, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SoftCard(
    onTap: onTap,
    color: context.colors.surfaceTint,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        const GlossyIcon(
          Icons.notifications_active_rounded,
          tone: IconTone.purple,
          size: 40,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${order.brandName} wants to book you',
                style: context.text.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                order.respondBy == null
                    ? order.serviceTitle
                    : timeLeft(order.respondBy!),
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.accentPink,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.arrow_forward_rounded,
          color: context.colors.accent,
        ),
      ],
    ),
  );
}

/// Shown until the profile is approved and listed, with what is missing.
class CreatorSetupBanner extends StatelessWidget {
  const CreatorSetupBanner({super.key, required this.profile, required this.onTap});

  final CreatorProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (title, body, tone) = switch (profile.status) {
      ProfileStatus.pendingReview => (
        'Profile under review',
        'We’ll let you know once you’re listed for brands.',
        IconTone.orange,
      ),
      ProfileStatus.changesRequested => (
        'Changes requested',
        profile.reviewNote ?? 'Update your profile and send it again.',
        IconTone.pink,
      ),
      ProfileStatus.rejected => (
        'Profile not approved',
        profile.reviewNote ?? 'Update your profile and send it again.',
        IconTone.pink,
      ),
      ProfileStatus.suspended => (
        'Profile hidden',
        profile.hiddenReasons.isEmpty
            ? 'Contact support to get listed again.'
            : profile.hiddenReasons.join(' '),
        IconTone.pink,
      ),
      _ => (
        'Finish your setup',
        'Brands can find and book you once your profile is approved.',
        IconTone.purple,
      ),
    };
    return SoftCard(
      onTap: onTap,
      color: context.colors.surfaceTint,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          GlossyIcon(Icons.verified_user_rounded, tone: tone, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleMedium),
                const SizedBox(height: 2),
                Text(body, style: context.text.bodySmall.muted(context)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_rounded, color: context.colors.accent),
        ],
      ),
    );
  }
}

/// The creator's home while their profile and bookings load.
class CreatorDashboardSkeleton extends StatelessWidget {
  const CreatorDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const HomeSkeleton(
    children: [
      HeroBone(),
      SizedBox(height: 12),
      BoneStatsCard(),
      SizedBox(height: 12),
      ActionTileBones(count: 4, gap: 10),
      SizedBox(height: 22),
      Bone(share: 0.46, height: 18),
      SizedBox(height: 14),
      BoneCard(),
    ],
  );
}
