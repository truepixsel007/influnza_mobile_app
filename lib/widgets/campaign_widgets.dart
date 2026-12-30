import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_typography.dart';
import '../core/utils/formatters.dart';
import '../models/campaign.dart';
import '../models/campaign_application.dart';
import 'category_visuals.dart';
import 'expandable_text.dart';
import 'soft_card.dart';
import 'status_widgets.dart';
import 'adaptive_rows.dart';

/// First letter of the brand on a colour that stays the same for that brand.
class BrandMonogram extends StatelessWidget {
  const BrandMonogram(this.brand, {super.key, this.size = 40});

  final String brand;
  final double size;

  @override
  Widget build(BuildContext context) {
    final code = brand.codeUnits.fold(0, (sum, unit) => sum + unit);
    final tone = IconTone.values[code % IconTone.values.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tone.soft(context.colors),
          borderRadius: BorderRadius.circular(size * 0.32),
        ),
        child: Text(
          brand.characters.first.toUpperCase(),
          textScaler: TextScaler.noScaling,
          style: AppTypography.style(
            size: size * 0.44,
            weight: FontWeight.w800,
            color: Color.lerp(tone.colors.last, context.colors.ink, 0.35),
          ),
        ),
      ),
    );
  }
}

/// Brand, category and age, as on the top line of a feed post.
class CampaignByline extends StatelessWidget {
  const CampaignByline(this.campaign, {super.key, this.trailing});

  final Campaign campaign;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      BrandMonogram(campaign.brand),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              campaign.brand,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleMedium,
            ),
            const SizedBox(height: 1),
            Text(
              '${campaign.category.name} · ${timeAgo(campaign.postedAt)}',
              style: context.text.bodySmall.muted(context),
            ),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

/// What creators make, how many are needed, and who it is for.
class CampaignTags extends StatelessWidget {
  const CampaignTags(this.campaign, {super.key});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      StatusPill(campaign.category.name, icon: serviceVisual(campaign.type).$1),
      StatusPill(
        campaign.creatorsNeeded == 1
            ? '1 creator'
            : '${campaign.creatorsNeeded} creators',
        tone: PillTone.pink,
        icon: Icons.group_rounded,
      ),
      for (final niche in campaign.niches.take(2))
        StatusPill(niche.name, tone: PillTone.pink, icon: nicheVisual(niche).$1),
      if (campaign.city case final city?) StatusPill(city, icon: Icons.location_on_rounded),
    ],
  );
}

class CampaignFact extends StatelessWidget {
  const CampaignFact(this.icon, this.label, {super.key});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: context.colors.accent),
      const SizedBox(width: 5),
      Flexible(child: Text(label, style: context.text.labelMedium)),
    ],
  );
}

/// How many applied, or how many wait for an answer when the API sends only
/// that. Null when it says neither.
String? applicantsLabel(Campaign campaign) => switch (campaign) {
  Campaign(:final applicants?) => applicantCount(applicants),
  Campaign(:final awaitingDecision?) => '$awaitingDecision to review',
  _ => null,
};

String applicantCount(int count) =>
    count == 1 ? '1 applicant' : '$count applicants';

/// Days left to apply, or the post's state when it is not open.
String campaignDeadlineLabel(Campaign campaign) {
  if (campaign.status != CampaignStatus.open) return campaign.status.label;
  final days = campaign.daysLeft();
  return days == null ? 'Open' : daysLeftLabel(days);
}

/// A requirement in the feed. Brands and creators see the same post with
/// their own [trailing] control and [action].
class CampaignCard extends StatelessWidget {
  const CampaignCard({
    super.key,
    required this.campaign,
    required this.onTap,
    required this.action,
    this.trailing,
    this.coverUrl,
    this.footer,
  });

  final Campaign campaign;
  final VoidCallback onTap;
  final Widget action;
  final Widget? trailing;

  /// The brand's picture for the post, if it added one.
  final String? coverUrl;

  /// Shown under everything else.
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CampaignByline(campaign, trailing: trailing),
          if (coverUrl case final url?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  url,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(campaign.title, style: context.text.titleMedium),
          const SizedBox(height: 2),
          Text(
            campaign.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall.muted(context),
          ),
          const SizedBox(height: 8),
          CampaignTags(campaign),
          const SizedBox(height: 10),
          TrailingRow(
            gap: 10,
            trailing: action,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  moneyRange(campaign.budgetMinPaise, campaign.budgetMaxPaise),
                  style: context.text.titleMedium?.copyWith(
                    color: context.colors.accent,
                  ),
                ),
                Text(
                  [
                    campaignDeadlineLabel(campaign),
                    ?applicantsLabel(campaign),
                  ].join(' · '),
                  style: context.text.bodySmall.muted(context),
                ),
              ],
            ),
          ),
          ?footer,
        ],
      ),
    ),
  );
}

/// The whole brief, at the top of both campaign screens.
class CampaignBriefCard extends StatelessWidget {
  const CampaignBriefCard(
    this.campaign, {
    super.key,
    this.descriptionLines = 2,
    this.budgetLabel = 'Budget per creator',
  });

  final Campaign campaign;

  /// Lines shown before "See more".
  final int descriptionLines;
  final String budgetLabel;

  @override
  Widget build(BuildContext context) {
    final applyBy = campaign.applyBy;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CampaignByline(campaign),
          const SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text(campaign.title, style: context.text.titleLarge),
          ),
          const SizedBox(height: 4),
          ExpandableText(
            campaign.description,
            lines: descriptionLines,
            style: context.text.bodyMedium.muted(context),
          ),
          const SizedBox(height: 10),
          CampaignTags(campaign),
          if (campaign.languages.isNotEmpty) ...[
            const SizedBox(height: 8),
            CampaignFact(Icons.translate_rounded, campaign.languages.join(', ')),
          ],
          for (final link in campaign.links) ...[
            const SizedBox(height: 6),
            CampaignFact(Icons.link_rounded, link),
          ],
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          EqualRow(
            children: [
              _detail(
                context,
                moneyRange(campaign.budgetMinPaise, campaign.budgetMaxPaise),
                budgetLabel,
              ),
              _detail(
                context,
                applyBy == null ? '—' : shortDate(applyBy),
                campaignDeadlineLabel(campaign),
              ),
              _detail(
                context,
                '${campaign.applicants ?? campaign.awaitingDecision ?? '—'}',
                campaign.applicants == null && campaign.awaitingDecision != null
                    ? 'To review'
                    : campaign.applicants == 1
                    ? 'Applicant'
                    : 'Applicants',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detail(BuildContext context, String value, String label) =>
      MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(value, style: context.text.titleMedium),
            ),
            Text(label, style: context.text.bodySmall.muted(context)),
          ],
        ),
      );
}

class ApplicationStatusPill extends StatelessWidget {
  const ApplicationStatusPill(this.status, {super.key});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) => StatusPill(
    status == ApplicationStatus.pending ? 'Sent' : status.label,
    tone: switch (status) {
      ApplicationStatus.pending => PillTone.amber,
      ApplicationStatus.shortlisted => PillTone.purple,
      ApplicationStatus.hired => PillTone.green,
      ApplicationStatus.passed || ApplicationStatus.withdrawn => PillTone.red,
    },
    icon: switch (status) {
      ApplicationStatus.pending => Icons.schedule_rounded,
      ApplicationStatus.shortlisted => Icons.star_rounded,
      ApplicationStatus.hired => Icons.check_circle_rounded,
      ApplicationStatus.passed => Icons.cancel_rounded,
      ApplicationStatus.withdrawn => Icons.undo_rounded,
    },
  );
}

class CampaignStatusPill extends StatelessWidget {
  const CampaignStatusPill(this.campaign, {super.key});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) => StatusPill(
    campaign.status.label,
    tone: switch (campaign.status) {
      CampaignStatus.pendingReview => PillTone.amber,
      CampaignStatus.open => PillTone.green,
      CampaignStatus.rejected || CampaignStatus.closed => PillTone.red,
    },
  );
}

/// Price, delivery time and revisions of an offer, side by side.
class OfferSummary extends StatelessWidget {
  const OfferSummary({
    super.key,
    required this.pricePaise,
    required this.priceLabel,
    required this.deliveryDays,
    this.revisions,
  });

  final int pricePaise;
  final String priceLabel;
  final int deliveryDays;
  final int? revisions;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: context.colors.field,
      borderRadius: BorderRadius.circular(16),
    ),
    child: EqualRow(
      children: [
        _cell(context, money(pricePaise), priceLabel),
        _cell(context, dayCount(deliveryDays), 'Delivery time'),
        if (revisions case final count?)
          _cell(context, '$count', count == 1 ? 'Revision' : 'Revisions'),
      ],
    ),
  );

  Widget _cell(BuildContext context, String value, String label) =>
      MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(value, style: context.text.titleMedium),
            ),
            const SizedBox(height: 1),
            Text(label, style: context.text.bodySmall.muted(context)),
          ],
        ),
      );
}
