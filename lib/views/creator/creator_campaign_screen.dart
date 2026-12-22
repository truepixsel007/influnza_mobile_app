import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/campaign.dart';
import '../../models/campaign_application.dart';
import '../../viewmodels/creator_campaigns_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/bottom_action_bar.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/motion.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_widgets.dart';
import 'apply_sheet.dart';
import 'creator_campaign_widgets.dart';
import '../../widgets/confirm_dialog.dart';

/// One campaign, with the apply button or the creator's application. Loads
/// the campaign when it is not in the feed, as from a notification.
class CreatorCampaignScreen extends StatefulWidget {
  const CreatorCampaignScreen({
    super.key,
    required this.campaignId,
    required this.viewModel,
    this.onOpenOrder,
  });

  final String campaignId;
  final CreatorCampaignsViewModel viewModel;

  /// Opens the order a hire created.
  final ValueChanged<String>? onOpenOrder;

  @override
  State<CreatorCampaignScreen> createState() => _CreatorCampaignScreenState();
}

class _CreatorCampaignScreenState extends State<CreatorCampaignScreen> {
  bool _loading = false;
  String? _error;

  CreatorCampaignsViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Always fetches the latest copy, so the status and places are current.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await _viewModel.loadCampaign(widget.campaignId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
  }

  Future<void> _withdraw(CampaignApplication application) async {
    final confirmed = await showConfirmDialog(
 context,
 icon: Icons.undo_rounded,
 title: 'Withdraw your application?',
 message: 'The brand will no longer see it.',
 cancelLabel: 'Keep it',
 confirmLabel: 'Withdraw',
);
    if (!confirmed || !mounted) return;
    final error = await _viewModel.withdraw(application);
    if (mounted) context.showMessage(error ?? 'Application withdrawn.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final campaign = _viewModel.campaign(widget.campaignId);
      final application = _viewModel.applicationFor(widget.campaignId);
      return Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Campaign'),
          actions: [
            SaveCampaignButton(
              campaignId: widget.campaignId,
              viewModel: _viewModel,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: AppBackground(
          child: SafeArea(
            bottom: false,
            child: ResponsiveBody(child: _body(campaign, application)),
          ),
        ),
        bottomNavigationBar: _actionBar(campaign, application),
      );
    },
  );

  Widget _body(Campaign? campaign, CampaignApplication? application) {
    if (campaign == null) {
      if (_loading) {
        return const SkeletonPage(
        children: [
          BoneCard(lines: 4),
          SizedBox(height: 22),
          Bone(share: 0.4, height: 18),
          SizedBox(height: 14),
          BoneRowsCard(),
        ],
      );
      }
      return LoadFailedView(
        message: _error ?? 'This campaign is no longer available.',
        onRetry: _load,
      );
    }
    return RefreshIndicator(
      onRefresh: ApiLogger.screens.onRefresh(_load),
      child: EntranceList(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          if (_error != null) ...[
            NoticeBanner(_error!, icon: Icons.cloud_off_rounded, tone: PillTone.amber),
            const SizedBox(height: 12),
          ],
          CampaignBriefCard(campaign, descriptionLines: 8),
          if (application != null) ...[
            const SectionHeader('Your application'),
            _SentApplication(
              application,
              busy: _viewModel.isBusy(application.id),
              onEdit: () => showApplySheet(
                context,
                _viewModel,
                campaign,
                editing: application,
              ),
              onWithdraw: () => _withdraw(application),
              onOpenOrder: widget.onOpenOrder,
            ),
          ] else ...[
            const SectionHeader('How it works'),
            const _Steps(),
          ],
          const BottomBarSpace(),
        ],
      ),
    );
  }

  Widget? _actionBar(Campaign? campaign, CampaignApplication? application) {
    if (campaign == null || application != null) return null;
    return BottomActionBar(
      child: GradientButton(
        label: campaign.isOpen ? 'Apply now' : 'This campaign is closed',
        trailingIcon: campaign.isOpen ? Icons.send_rounded : null,
        onPressed: campaign.isOpen
            ? () => showApplySheet(context, _viewModel, campaign)
            : null,
      ),
    );
  }
}

class _SentApplication extends StatelessWidget {
  const _SentApplication(
    this.application, {
    required this.busy,
    required this.onEdit,
    required this.onWithdraw,
    required this.onOpenOrder,
  });

  final CampaignApplication application;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onWithdraw;
  final ValueChanged<String>? onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final orderId = application.orderId;
    final editable = application.status == ApplicationStatus.pending;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sent ${timeAgo(application.appliedAt).toLowerCase()}',
                  style: context.text.bodyMedium.muted(context),
                ),
              ),
              ApplicationStatusPill(application.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(application.offer.pitch, style: context.text.bodyMedium),
          const SizedBox(height: 14),
          OfferSummary(
            pricePaise: application.offer.pricePaise,
            priceLabel: 'Your price',
            deliveryDays: application.offer.deliveryDays,
            revisions: application.offer.revisionsIncluded,
          ),
          const SizedBox(height: 12),
          switch (application.status) {
            ApplicationStatus.pending => const NoticeBanner(
              'The brand is reviewing applications.',
              icon: Icons.schedule_rounded,
              tone: PillTone.amber,
            ),
            ApplicationStatus.shortlisted => const NoticeBanner(
              'You’re shortlisted. The brand may hire you soon.',
              icon: Icons.star_rounded,
              tone: PillTone.purple,
            ),
            ApplicationStatus.hired => const NoticeBanner(
              'You’re hired. Start once the brand has paid for the booking.',
              icon: Icons.check_circle_rounded,
              tone: PillTone.green,
            ),
            ApplicationStatus.passed => const NoticeBanner(
              'The brand chose someone else this time.',
              icon: Icons.info_outline_rounded,
            ),
            ApplicationStatus.withdrawn => const NoticeBanner(
              'You withdrew this application.',
              icon: Icons.undo_rounded,
            ),
          },
          if (orderId != null && onOpenOrder != null) ...[
            const SizedBox(height: 12),
            GradientButton(
              label: 'Open the booking',
              height: 44,
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => onOpenOrder!(orderId),
            ),
          ] else if (editable || application.status == ApplicationStatus.shortlisted) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (editable) ...[
                  Expanded(
                    child: OutlinedButton(
                      style: compactOutlined,
                      onPressed: busy ? null : onEdit,
                      child: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: OutlinedButton(
                    style: compactOutlined,
                    onPressed: busy ? null : onWithdraw,
                    child: Text(busy ? 'Withdrawing…' : 'Withdraw'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  static const _steps = [
    (
      Icons.edit_note_rounded,
      'Send your pitch',
      'Add your idea, price, delivery time and revisions.',
    ),
    (
      Icons.how_to_reg_rounded,
      'The brand decides',
      'Your name and handle stay hidden until they pay.',
    ),
    (
      Icons.movie_creation_rounded,
      'Create and deliver',
      'Share a draft, then post once it’s approved.',
    ),
  ];

  @override
  Widget build(BuildContext context) => SoftCard(
    child: Column(
      children: [
        for (final (i, (icon, title, body)) in _steps.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StepIcon(icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleMedium),
                    const SizedBox(height: 1),
                    Text(body, style: context.text.bodyMedium.muted(context)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}
