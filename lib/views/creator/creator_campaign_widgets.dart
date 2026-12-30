import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/campaign.dart';
import '../../viewmodels/creator_campaigns_view_model.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/motion.dart';
import '../../widgets/status_widgets.dart';
import 'apply_sheet.dart';

class SaveCampaignButton extends StatelessWidget {
  const SaveCampaignButton({
    super.key,
    required this.campaignId,
    required this.viewModel,
  });

  final String campaignId;
  final CreatorCampaignsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final saved = viewModel.isSaved(campaignId);
    return IconButton(
      tooltip: saved ? 'Remove from saved' : 'Save campaign',
      onPressed: () => viewModel.toggleSaved(campaignId),
      icon: PopSwitcher(
        child: Icon(
          saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          key: ValueKey(saved),
          color: saved ? context.colors.accent : context.colors.muted,
        ),
      ),
    );
  }
}

class StepIcon extends StatelessWidget {
  const StepIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      color: context.colors.lavender,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, size: 18, color: context.colors.accent),
  );
}

/// A requirement in the creator's feed: apply from the post, or see where an
/// application stands.
class FeedCampaignCard extends StatelessWidget {
  const FeedCampaignCard({
    super.key,
    required this.campaign,
    required this.viewModel,
    required this.onOpen,
    this.trailing,
    this.coverUrl,
    this.footer,
  });

  final Campaign campaign;
  final CreatorCampaignsViewModel viewModel;
  final ValueChanged<Campaign> onOpen;

  /// In place of the button that saves the campaign.
  final Widget? trailing;
  final String? coverUrl;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final application = viewModel.applicationFor(campaign.id);
    return CampaignCard(
      campaign: campaign,
      onTap: () => onOpen(campaign),
      coverUrl: coverUrl,
      footer: footer,
      trailing:
          trailing ??
          SaveCampaignButton(campaignId: campaign.id, viewModel: viewModel),
      action: application != null
          ? ApplicationStatusPill(application.status)
          : campaign.isOpen
          ? GradientButton(
              label: 'Apply',
              compact: true,
              onPressed: () => showApplySheet(context, viewModel, campaign),
            )
          : const StatusPill('Closed'),
    );
  }
}
