import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../models/order.dart';
import '../../models/campaign.dart';
import '../../models/catalog.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/buyer_campaigns_view_model.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/status_widgets.dart';
import 'order_card.dart';
import 'requirement_widgets.dart';

enum CampaignSection {
  requirements('Requirements'),
  orders('Orders');

  const CampaignSection(this.label);

  final String label;
}

/// Feed of the buyer's requirements, and the orders they have paid for.
class BuyerCampaignsView extends StatelessWidget {
  const BuyerCampaignsView({
    super.key,
    required this.section,
    required this.onSection,
    required this.signedIn,
    required this.campaigns,
    required this.categories,
    required this.orders,
    required this.ordersError,
    required this.onRefresh,
    required this.onRetryOrders,
    required this.onPost,
    required this.onOpenCampaign,
    required this.onOpenOrder,
    required this.onBrowse,
  });

  final CampaignSection section;
  final ValueChanged<CampaignSection> onSection;
  final bool signedIn;
  final BuyerCampaignsViewModel campaigns;
  final List<ServiceCategory> categories;
  final List<Order> orders;
  final String? ordersError;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetryOrders;
  final ValueChanged<ServiceCategory?> onPost;
  final ValueChanged<Campaign> onOpenCampaign;
  final ValueChanged<Order> onOpenOrder;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) => TabPage(
    title: 'Campaigns',
    onRefresh: signedIn ? onRefresh : null,
    children: [
      SegmentedTabs<CampaignSection>(
        values: CampaignSection.values,
        selected: section,
        labelOf: (section) => section.label,
        onSelected: onSection,
      ),
      const SizedBox(height: 12),
      ...switch (section) {
        CampaignSection.requirements => _requirements(),
        CampaignSection.orders => _orders(),
      },
    ],
  );

  List<Widget> _requirements() => [
    RequirementComposer(categories: categories, onPost: onPost),
    const SizedBox(height: 12),
    if (signedIn && campaigns.status == LoadStatus.loading)
      const Padding(padding: EdgeInsets.all(48), child: LoadingView())
    else if (signedIn && campaigns.status == LoadStatus.failed)
      LoadFailedView(message: campaigns.error, onRetry: campaigns.load)
    else if (!signedIn || campaigns.campaigns.isEmpty)
      EmptyState(
        title: 'No campaigns yet',
        message: 'Tell creators what you need and let them come to you.',
        asset: AppAssets.creatorCelebration,
        actionLabel: 'Post a requirement',
        onAction: () => onPost(null),
      )
    else
      for (final campaign in campaigns.campaigns)
        PostedRequirementCard(
          key: ValueKey(campaign.id),
          campaign: campaign,
          pending: campaigns.pendingFor(campaign.id),
          onTap: () => onOpenCampaign(campaign),
        ),
  ];

  List<Widget> _orders() => [
    if (signedIn && ordersError != null && orders.isEmpty)
      LoadFailedView(message: ordersError, onRetry: onRetryOrders)
    else if (orders.isEmpty)
      EmptyState(
        title: 'No orders yet',
        message: 'Book a creator and track drafts and delivery here.',
        asset: AppAssets.bookingEmpty,
        visibleWidth: 0.67,
        actionLabel: 'Find creators',
        onAction: onBrowse,
      ),
    for (final order in orders)
      OrderCard(
        order,
        key: ValueKey(order.id),
        onTap: () => onOpenOrder(order),
      ),
  ];
}
