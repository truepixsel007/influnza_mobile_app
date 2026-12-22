import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/campaign.dart';
import '../../models/campaign_application.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/creator_campaigns_view_model.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_widgets.dart';
import 'creator_campaign_widgets.dart';

/// Feed of open requirements, and the ones the creator has applied to.
class CreatorCampaignsView extends StatefulWidget {
  const CreatorCampaignsView({
    super.key,
    required this.viewModel,
    required this.onOpen,
    required this.onFinishProfile,
  });

  final CreatorCampaignsViewModel viewModel;
  /// Opens a campaign by id.
  final ValueChanged<String> onOpen;

  /// Opens profile setup, for creators the API has not listed yet.
  final VoidCallback onFinishProfile;

  @override
  State<CreatorCampaignsView> createState() => _CreatorCampaignsViewState();
}

class _CreatorCampaignsViewState extends State<CreatorCampaignsView> {
  final _query = TextEditingController();

  CreatorCampaignsViewModel get _viewModel => widget.viewModel;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _clear() {
    _query.clear();
    _viewModel.clearFilters();
  }

  @override
  Widget build(BuildContext context) => TabPage(
    title: 'Campaigns',
    onRefresh: _viewModel.load,
    children: [
      SegmentedTabs<CampaignTab>(
        values: CampaignTab.values,
        selected: _viewModel.tab,
        labelOf: (tab) => tab.label,
        onSelected: _viewModel.showTab,
      ),
      const SizedBox(height: 12),
      ...switch (_viewModel.status) {
        LoadStatus.loading => const [SkeletonCards()],
        LoadStatus.failed => [
          LoadFailedView(message: _viewModel.error, onRetry: _viewModel.load),
        ],
        LoadStatus.ready => switch (_viewModel.tab) {
          CampaignTab.discover => _discover(),
          CampaignTab.applied => _applied(),
        },
      },
    ],
  );

  List<Widget> _discover() {
    if (_viewModel.notListed) {
      return [
        EmptyState(
          title: 'Get listed to see campaigns',
          message:
              'Brands’ campaigns open up once your profile is approved and '
              'listed. Finish your setup and send it for review.',
          scene: EmptyScene.setup,
          actionLabel: 'Finish setup',
          onAction: widget.onFinishProfile,
        ),
      ];
    }
    final results = _viewModel.results;
    final niches = AppScope.of(context).catalog.cached.niches;
    return [
      TextField(
        controller: _query,
        textInputAction: TextInputAction.search,
        onChanged: _viewModel.search,
        decoration: InputDecoration(
          hintText: 'Search brand or topic',
          prefixIcon: Icon(Icons.search_rounded, color: context.colors.accent),
        ),
      ),
      const SizedBox(height: 6),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final niche in [null, ...niches])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(niche?.label ?? 'All'),
                  selected: _viewModel.niche?.id == niche?.id,
                  onSelected: (_) => _viewModel.showNiche(niche),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      if (results.isEmpty)
        if (_viewModel.query.isEmpty && _viewModel.niche == null)
          const EmptyState(
            key: ValueKey('no campaigns'),
            scene: EmptyScene.campaigns,
            title: 'No open campaigns right now',
            message:
                'New campaigns appear here once brands post them. Pull down '
                'to check again.',
          )
        else
          EmptyState(
            key: const ValueKey('no match'),
            scene: EmptyScene.search,
            title: 'No campaigns match',
            message: 'Try another topic, or look through every campaign.',
            actionLabel: 'Show all campaigns',
            onAction: _clear,
          ),
      for (final campaign in results) _card(campaign),
    ];
  }

  List<Widget> _applied() => [
    if (_viewModel.sent.isEmpty)
      EmptyState(
        title: 'No applications yet',
        message: 'Apply to a campaign and follow the brand’s answer here.',
        scene: EmptyScene.applications,
        actionLabel: 'Find campaigns',
        onAction: () => _viewModel.showTab(CampaignTab.discover),
      ),
    for (final application in _viewModel.sent)
      if (_viewModel.campaign(application.campaignId) case final campaign?)
        _card(campaign)
      else
        _ApplicationRow(
          key: ValueKey(application.id),
          application: application,
          onOpen: () => widget.onOpen(application.campaignId),
        ),
  ];

  Widget _card(Campaign campaign) => FeedCampaignCard(
    key: ValueKey(campaign.id),
    campaign: campaign,
    viewModel: _viewModel,
    onOpen: (campaign) => widget.onOpen(campaign.id),
  );
}

class _ApplicationRow extends StatelessWidget {
  const _ApplicationRow({
    super.key,
    required this.application,
    required this.onOpen,
  });

  final CampaignApplication application;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SoftCard(
      onTap: onOpen,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Campaign application', style: context.text.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '${money(application.offer.pricePaise)} · '
                  '${dayCount(application.offer.deliveryDays)} · '
                  'sent ${timeAgo(application.appliedAt).toLowerCase()}',
                  style: context.text.bodySmall.muted(context),
                ),
              ],
            ),
          ),
          ApplicationStatusPill(application.status),
        ],
      ),
    ),
  );
}
