import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/order.dart';
import '../../models/service_offering.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/home_widgets.dart';
import 'service_sheet.dart';

/// Opened by the centre button of the Creator bar.
Future<void> showCreateSheet(
  BuildContext context,
  CreatorViewModel viewModel, {
  required VoidCallback onFindCampaigns,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (sheetContext) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Create', style: sheetContext.text.headlineSmall),
        const SizedBox(height: 12),
        MenuCard([
          MenuItem(
            Icons.campaign_rounded,
            IconTone.orange,
            'Apply to a campaign',
            () {
              Navigator.pop(sheetContext);
              onFindCampaigns();
            },
          ),
          MenuItem(Icons.add_rounded, IconTone.purple, 'Add a service', () {
            Navigator.pop(sheetContext);
            showAddServiceSheet(context, viewModel);
          }),
          MenuItem(
            Icons.send_rounded,
            IconTone.pink,
            viewModel.awaitingDraft.isEmpty
                ? 'Submit a draft'
                : 'Submit a draft (${viewModel.awaitingDraft.length} waiting)',
            () {
              Navigator.pop(sheetContext);
              showSubmitDraftSheet(context, viewModel);
            },
          ),
        ]),
      ],
    ),
  ),
);

/// Adds a service, or edits [editing], with the service types from the
/// catalog.
Future<void> showAddServiceSheet(
  BuildContext context,
  CreatorViewModel viewModel, {
  ServiceOffering? editing,
}) async {
  final catalog = AppScope.of(context).catalog;
  try {
    await catalog.catalog();
  } on Object catch (e) {
    if (context.mounted) context.showMessage(messageOf(e));
    return;
  }
  if (!context.mounted) return;
  final saved = await showServiceSheet(
    context,
    categories: catalog.cached.categories,
    editing: editing,
    onSave: (draft) => editing == null
        ? viewModel.addService(draft)
        : viewModel.updateService(editing.id, draft),
  );
  if (saved && context.mounted) {
    context.showMessage(
      editing == null
          ? 'Service saved. Brands see it with the platform fee added.'
          : 'Service updated.',
    );
  }
}

/// Asks which order the draft is for when [order] is not given and more
/// than one is waiting.
Future<void> showSubmitDraftSheet(
  BuildContext context,
  CreatorViewModel viewModel, {
  Order? order,
}) async {
  final waiting = viewModel.awaitingDraft;
  if (order == null && waiting.isEmpty) {
    context.showMessage('No bookings need a draft right now.');
    return;
  }
  var target = order ?? waiting.first;
  final choices = order == null ? waiting : [order];
  final saved = await showFormSheet(
    context,
    title: 'Submit a draft',
    message:
        'Share a private link to your draft (Google Drive, Dropbox, '
        'WeTransfer). The brand has 72 hours to review it.',
    submitLabel: 'Send for approval',
    header: StatefulBuilder(
      builder: (context, setState) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in choices)
            ChoiceChip(
              label: Text('${option.brandName} · ${option.serviceTitle}'),
              selected: option.id == target.id,
              onSelected: (_) => setState(() => target = option),
            ),
        ],
      ),
    ),
    fields: const [
      FormFieldSpec(
        key: 'link',
        label: 'Draft link',
        hint: 'https://',
        validator: Validators.postLink,
        keyboardType: TextInputType.url,
      ),
      FormFieldSpec(
        key: 'note',
        label: 'Note (optional)',
        hint: 'First cut, 32 seconds',
        validator: _optional,
        capitalization: TextCapitalization.sentences,
        maxLines: 2,
        maxLength: 300,
      ),
    ],
    onSubmit: (values) => viewModel.submitDraft(
      target.id,
      url: values['link']!.trim(),
      note: values['note'],
    ),
  );
  if (saved && context.mounted) {
    context.showMessage('Draft sent to ${target.brandName}.');
  }
}

/// Asks for an optional reason, then declines.
Future<void> showDeclineSheet(
  BuildContext context,
  CreatorViewModel viewModel,
  Order order,
) async {
  final declined = await showFormSheet(
    context,
    title: 'Decline ${order.brandName}?',
    message: 'The brand gets a refund for the booking.',
    submitLabel: 'Decline booking',
    fields: const [
      FormFieldSpec(
        key: 'note',
        label: 'Reason (optional)',
        hint: 'Fully booked this month',
        validator: _optional,
        capitalization: TextCapitalization.sentences,
        maxLines: 2,
        maxLength: 300,
      ),
    ],
    onSubmit: (values) =>
        viewModel.respond(order.id, accept: false, note: values['note']),
  );
  if (declined && context.mounted) {
    context.showMessage('${order.brandName} declined.');
  }
}

/// Asks for the live Instagram link, which completes the order.
Future<void> showLiveLinkSheet(
  BuildContext context,
  CreatorViewModel viewModel,
  Order order,
) async {
  final sent = await showFormSheet(
    context,
    title: 'Share the live post',
    message: 'Paste the link to the post on Instagram. This completes the order.',
    submitLabel: 'Complete order',
    fields: const [
      FormFieldSpec(
        key: 'url',
        label: 'Instagram link',
        hint: 'https://www.instagram.com/reel/…',
        validator: Validators.postLink,
        keyboardType: TextInputType.url,
      ),
    ],
    onSubmit: (values) => viewModel.submitLiveLink(order.id, values['url']!),
  );
  if (sent && context.mounted) {
    context.showMessage('Order complete. You’ll be paid ${money(order.totalPaise)}.');
  }
}

String? _optional(String? _) => null;
