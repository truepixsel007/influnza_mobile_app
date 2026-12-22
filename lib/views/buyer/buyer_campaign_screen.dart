import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../models/campaign.dart';
import '../../models/campaign_application.dart';
import '../../models/creator_listing.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/buyer_campaigns_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_bar_actions.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/motion.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_widgets.dart';
import 'application_card.dart';
import '../../widgets/confirm_dialog.dart';

/// Tabs of applications, in the order a brand works through them.
const _tabs = [
  ApplicationStatus.pending,
  ApplicationStatus.shortlisted,
  ApplicationStatus.hired,
  ApplicationStatus.passed,
];

/// One of the brand's campaigns and its applicants.
class BuyerCampaignScreen extends StatefulWidget {
  const BuyerCampaignScreen({
    super.key,
    required this.campaignId,
    required this.viewModel,
    required this.onOpenCreator,
    required this.onEdit,
    required this.onOpenOrder,
  });

  final String campaignId;
  final BuyerCampaignsViewModel viewModel;
  final ValueChanged<CreatorListing> onOpenCreator;

  /// Opens the form to edit a campaign that is in review or not approved.
  final ValueChanged<Campaign> onEdit;

  /// Opens an order, as after a hire.
  final ValueChanged<String> onOpenOrder;

  @override
  State<BuyerCampaignScreen> createState() => _BuyerCampaignScreenState();
}

class _BuyerCampaignScreenState extends State<BuyerCampaignScreen> {
  ApplicationStatus _status = ApplicationStatus.pending;

  BuyerCampaignsViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel.loadDetail(widget.campaignId);
  }

  Future<void> _close(Campaign campaign) async {
    final confirmed = await showConfirmDialog(
 context,
 icon: Icons.event_busy_rounded,
 title: 'Close this campaign?',
 message: 'Creators can no longer apply, and you can’t hire from it.',
 cancelLabel: 'Keep it open',
 confirmLabel: 'Close campaign',
 destructive: true,
);
    if (!confirmed || !mounted) return;
    final error = await _viewModel.close(campaign.id);
    if (mounted) context.showMessage(error ?? 'Campaign closed.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final id = widget.campaignId;
      final campaign = _viewModel.campaign(id);
      final editable =
          campaign != null &&
          (campaign.status == CampaignStatus.pendingReview ||
              campaign.status == CampaignStatus.rejected);
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Campaign'),
          actions: [
            if (campaign != null)
              AppBarActions([
                if (editable)
                  AppBarAction(
                    label: 'Edit campaign',
                    icon: Icons.edit_rounded,
                    onPressed: () => widget.onEdit(campaign),
                  ),
                if (editable || campaign.status == CampaignStatus.open)
                  AppBarAction(
                    label: 'Close campaign',
                    icon: Icons.lock_outline_rounded,
                    destructive: true,
                    onPressed: () => _close(campaign),
                  ),
              ]),
          ],
        ),
        body: AppBackground(
          child: SafeArea(
            bottom: false,
            child: ResponsiveBody(child: _body(campaign)),
          ),
        ),
      );
    },
  );

  Widget _body(Campaign? campaign) {
    final id = widget.campaignId;
    final status = _viewModel.detailStatus(id);
    if (campaign == null) {
      return status == LoadStatus.failed
          ? LoadFailedView(
              message: _viewModel.detailError(id),
              onRetry: () => _viewModel.loadDetail(id),
            )
          : const SkeletonPage(
            children: [
              BoneCard(lines: 4),
              SizedBox(height: 22),
              Bone(share: 0.4, height: 18),
              SizedBox(height: 14),
              BoneRowsCard(),
            ],
          );
    }
    final shown = _viewModel.applicationsFor(id, _status);
    final canHire =
        campaign.status == CampaignStatus.open && campaign.placesLeft > 0;
    return RefreshIndicator(
      onRefresh: ApiLogger.screens.onRefresh(
        () => _viewModel.loadDetail(id),
      ),
      child: EntranceList(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          12 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          ..._statusNotice(campaign),
          CampaignBriefCard(campaign, descriptionLines: 5),
          const SizedBox(height: 12),
          SegmentedTabs<ApplicationStatus>(
            values: _tabs,
            selected: _status,
            labelOf: (status) {
              final count = _viewModel.applicationsFor(id, status).length;
              final label = status == ApplicationStatus.pending
                  ? 'New'
                  : status.label;
              return count == 0 ? label : '$label $count';
            },
            onSelected: (status) => setState(() => _status = status),
          ),
          const SizedBox(height: 12),
          if (status == LoadStatus.loading && shown.isEmpty)
            const SkeletonCards(count: 2)
          else if (status == LoadStatus.failed && shown.isEmpty)
            LoadFailedView(
              message: _viewModel.detailError(id),
              onRetry: () => _viewModel.loadDetail(id),
            )
          else if (shown.isEmpty)
            EmptyNote(
              key: ValueKey(_status),
              switch (_status) {
                ApplicationStatus.pending =>
                  campaign.status == CampaignStatus.open
                      ? 'No new applications. Creators can see your campaign now.'
                      : 'Creators can apply once the campaign is open.',
                ApplicationStatus.shortlisted =>
                  'Creators you shortlist appear here.',
                ApplicationStatus.hired => 'Creators you hire appear here.',
                _ => 'Creators you pass on appear here.',
              },
              icon: Icons.group_rounded,
            ),
          for (final application in shown)
            ApplicationCard(
              key: ValueKey(application.id),
              application: application,
              viewModel: _viewModel,
              canHire: canHire,
              onOpenCreator: widget.onOpenCreator,
              onHired: (orderId) {
                if (orderId != null) widget.onOpenOrder(orderId);
              },
            ),
        ],
      ),
    );
  }

  List<Widget> _statusNotice(Campaign campaign) {
    final (String? text, PillTone tone) = switch (campaign.status) {
      CampaignStatus.pendingReview => (
        'Our team is reviewing this campaign. Creators see it once approved.',
        PillTone.amber,
      ),
      CampaignStatus.rejected => (
        campaign.rejectionReason == null
            ? 'This campaign wasn’t approved. Edit it to send it again.'
            : 'Not approved: ${campaign.rejectionReason}. Edit it to send it again.',
        PillTone.red,
      ),
      CampaignStatus.closed => ('This campaign is closed.', PillTone.purple),
      CampaignStatus.open => (
        campaign.placesLeft == 0 ? 'Every place is filled.' : null,
        PillTone.green,
      ),
    };
    if (text == null) return const [];
    return [
      NoticeBanner(text, icon: Icons.info_outline_rounded, tone: tone),
      const SizedBox(height: 12),
    ];
  }
}
