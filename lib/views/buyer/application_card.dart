import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/campaign_application.dart';
import '../../models/creator_listing.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/buyer_campaigns_view_model.dart';
import '../../widgets/app_art.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/expandable_text.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import 'creator_profile_tabs.dart';

/// A creator's application as the brand reviews it. The creator stays masked
/// until hired and paid.
class ApplicationCard extends StatelessWidget {
  const ApplicationCard({
    super.key,
    required this.application,
    required this.viewModel,
    required this.canHire,
    required this.onOpenCreator,
    required this.onHired,
  });

  final CampaignApplication application;
  final BuyerCampaignsViewModel viewModel;

  /// False once the campaign is closed or every place is filled.
  final bool canHire;
  final ValueChanged<CreatorListing>? onOpenCreator;

  /// Called with the order a paid hire created, when the API returned one.
  final ValueChanged<String?> onHired;

  String get _name => application.creator?.maskedName ?? 'Creator';

  Future<void> _decide(BuildContext context, ApplicationStatus status) async {
    // The card may leave the tab once decided, so keep the navigator's
    // context rather than this one.
    final navigator = Navigator.of(context);
    final error = await viewModel.decide(application, status);
    if (!navigator.mounted) return;
    navigator.context.showMessage(
      error ??
          (status == ApplicationStatus.shortlisted
              ? '$_name shortlisted.'
              : 'You passed on $_name.'),
    );
  }

  Future<void> _hire(BuildContext context) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hire $_name?'),
        content: Text(
          'You’ll pay the booking amount now to hire this creator at '
          '${money(application.offer.pricePaise)} plus the platform fee. '
          'Their name and handle are shared once paid.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue to pay'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final result = await viewModel.hire(application);
      if (!navigator.mounted) return;
      navigator.context.showMessage(
        result.isPaid
            ? 'Hired. The order is under Campaigns, Orders.'
            : 'Payment is processing. We’ll update the order once it clears.',
      );
      onHired(result.orders.firstOrNull?.id);
    } on Object catch (e) {
      if (navigator.mounted) navigator.context.showMessage(messageOf(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final creator = application.creator;
    final busy = viewModel.isBusy(application.id);
    final offer = application.offer;
    final status = application.status;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              button: creator != null,
              hint: creator == null ? null : 'Opens the creator’s profile',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: creator == null || onOpenCreator == null
                    ? null
                    : () => onOpenCreator!(creator),
                child: Row(
                  children: [
                    CharacterAvatar(
                      creator?.avatar ?? CreatorAvatar.forId(application.id),
                      size: 48,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(_name, style: context.text.titleMedium),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: AppColors.primary,
                                semanticLabel: 'Verified',
                              ),
                            ],
                          ),
                          Text(
                            [
                              if (creator != null && creator.location.isNotEmpty)
                                creator.location,
                              timeAgo(application.appliedAt),
                            ].join(' · '),
                            style: context.text.bodySmall.muted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ApplicationStatusPill(status),
                  ],
                ),
              ),
            ),
            if (creator != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CampaignFact(Icons.group_rounded, compactCount(creator.followers)),
                  if (creator.engagementRate != null)
                    CampaignFact(
                      Icons.favorite_rounded,
                      '${creator.engagementRate!.toStringAsFixed(1)}%',
                    ),
                  if (creator.rating != null) RatingLabel(creator.rating!),
                ],
              ),
            ],
            const SizedBox(height: 10),
            ExpandableText(offer.pitch, style: context.text.bodyMedium!),
            const SizedBox(height: 12),
            OfferSummary(
              pricePaise: offer.pricePaise,
              priceLabel: 'Their price',
              deliveryDays: offer.deliveryDays,
              revisions: offer.revisionsIncluded,
            ),
            if (status == ApplicationStatus.pending ||
                status == ApplicationStatus.shortlisted) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: compactOutlined,
                      onPressed: busy
                          ? null
                          : () => _decide(context, ApplicationStatus.passed),
                      child: const Text('Pass'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (status == ApplicationStatus.pending)
                    Expanded(
                      child: OutlinedButton(
                        style: compactOutlined,
                        onPressed: busy
                            ? null
                            : () => _decide(context, ApplicationStatus.shortlisted),
                        child: const Text('Shortlist'),
                      ),
                    ),
                  if (status == ApplicationStatus.pending) const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      label: 'Hire',
                      height: 44,
                      isLoading: busy,
                      onPressed: canHire ? () => _hire(context) : null,
                    ),
                  ),
                ],
              ),
            ],
            if (status == ApplicationStatus.hired) ...[
              const SizedBox(height: 12),
              const NoticeBanner(
                'Hired. Follow the work under Campaigns, Orders.',
                icon: Icons.check_circle_rounded,
                tone: PillTone.green,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
