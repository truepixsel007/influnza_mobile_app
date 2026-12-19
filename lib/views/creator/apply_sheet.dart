import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/campaign.dart';
import '../../models/campaign_application.dart';
import '../../viewmodels/creator_campaigns_view_model.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/success_sheet.dart';

/// Collects a pitch, price, delivery time and revisions, then sends the
/// application, or changes [editing] while the brand has not acted on it.
Future<void> showApplySheet(
  BuildContext context,
  CreatorCampaignsViewModel viewModel,
  Campaign campaign, {
  CampaignApplication? editing,
}) async {
  final offer = editing?.offer;
  final sent = await showFormSheet(
    context,
    title: editing == null ? 'Apply to ${campaign.brand}' : 'Edit your application',
    message: campaign.title,
    submitLabel: editing == null ? 'Send application' : 'Save changes',
    fields: [
      FormFieldSpec(
        key: 'pitch',
        label: 'Your pitch',
        hint: 'What would you make, and why are you a good fit?',
        validator: Validators.proposal,
        keyboardType: TextInputType.multiline,
        capitalization: TextCapitalization.sentences,
        maxLength: 1000,
        maxLines: 4,
        initial: offer?.pitch,
      ),
      FormFieldSpec(
        key: 'price',
        label: 'Your price (₹)',
        hint: '2500',
        validator: Validators.price,
        keyboardType: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 7,
        helper: (_) => _budgetHelp(campaign),
        initial: offer == null ? null : '${offer.pricePaise ~/ 100}',
      ),
      FormFieldSpec(
        key: 'days',
        label: 'Delivery time',
        hint: '5',
        suffix: 'days',
        validator: _days,
        keyboardType: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 2,
        initial: offer == null ? null : '${offer.deliveryDays}',
      ),
      FormFieldSpec(
        key: 'revisions',
        label: 'Revisions included',
        hint: '1',
        validator: _revisions,
        keyboardType: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 1,
        initial: '${offer?.revisionsIncluded ?? 1}',
      ),
    ],
    onSubmit: (values) {
      final next = ApplicationOffer(
        pitch: values['pitch']!.trim(),
        pricePaise: int.parse(values['price']!.trim()) * 100,
        deliveryDays: int.parse(values['days']!.trim()),
        revisionsIncluded: int.parse(values['revisions']!.trim()),
      );
      return editing == null
          ? viewModel.apply(campaign, next)
          : viewModel.updateApplication(editing, next);
    },
  );
  if (!sent || !context.mounted) return;
  if (editing != null) return;
  await showSuccessSheet(
    context,
    title: 'Application sent',
    message:
        '${campaign.brand} will review your pitch. Track it under '
        'Campaigns, Applied.',
  );
}

String _budgetHelp(Campaign campaign) {
  if (campaign.budgetMinPaise == null && campaign.budgetMaxPaise == null) {
    return 'Brands see your price with the platform fee added.';
  }
  final budget = moneyRange(campaign.budgetMinPaise, campaign.budgetMaxPaise);
  return 'Budget: $budget per creator. Brands see your price with the platform fee added.';
}

String? _days(String? value) {
  final days = int.tryParse((value ?? '').trim());
  if (days == null || days < 1) return 'Enter the number of days you need.';
  return days > 60 ? 'Keep it within 60 days.' : null;
}

String? _revisions(String? value) {
  final count = int.tryParse((value ?? '').trim());
  return count == null || count > 5 ? 'Enter 0 to 5.' : null;
}
