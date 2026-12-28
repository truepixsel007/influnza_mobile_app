import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/order.dart';
import '../../models/support.dart';
import '../../models/user_role.dart';
import '../../services/payment_gateway.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/order_detail_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/bottom_action_bar.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/motion.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_widgets.dart';
import '../../widgets/glass_sheet.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/adaptive_rows.dart';

/// One order, for the brand who placed it or the creator who received it.
/// The buttons follow the `actions` the API sends, so they always match
/// what the user may do now.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.initial,
    this.onChanged,
  });

  final String orderId;

  /// The copy from a list, shown while the full order loads.
  final Order? initial;

  /// Called with the latest copy after every change.
  final ValueChanged<Order>? onChanged;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late final _viewModel = OrderDetailViewModel(
    AppScope.of(context).orders,
    AppScope.of(context).payments,
    widget.orderId,
    initial: widget.initial,
  )
    ..onChanged = widget.onChanged
    ..load();

  late final bool _isCreator = AppScope.of(context).session.role == UserRole.creator;

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _report(String? error, String success) {
    if (!mounted) return;
    context.showMessage(error ?? success);
  }

  Future<void> _open(Uri url) async {
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && mounted) context.showMessage('Couldn’t open that link.');
  }

  // ------------------------------------------------------------ actions

  Future<void> _accept() async =>
      _report(await _viewModel.accept(), 'Accepted. The brand pays the balance next.');

  Future<void> _decline() => showFormSheet(
    context,
    title: 'Decline this booking?',
    message: 'The brand gets a refund. You can decline until your first draft.',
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
    onSubmit: (values) => _viewModel.decline(values['note']),
  );

  Future<void> _submitDraft() => showFormSheet(
    context,
    title: 'Submit a draft',
    message: 'Share a private link to your draft (Google Drive, Dropbox, '
        'WeTransfer). The brand has 72 hours to review it.',
    submitLabel: 'Send for approval',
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
    onSubmit: (values) =>
        _viewModel.submitDraft(url: values['link'], note: values['note']),
  );

  Future<void> _submitLive() => showFormSheet(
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
    onSubmit: (values) => _viewModel.submitLiveLink(values['url']!.trim()),
  );

  Future<void> _payBalance() async {
    final error = await _viewModel.payBalance();
    if (!mounted) return;
    if (error == const PaymentCancelled().message) return context.showMessage(error!);
    _report(error, 'Paid. The creator can start now.');
  }

  Future<void> _approve() async {
    final order = _viewModel.order!;
    final confirmed = await _confirm(
      'Approve this draft?',
      order.requiresPosting
          ? 'The creator then has 72 hours to post it.'
          : 'This completes the order.',
      'Approve',
    );
    if (confirmed) _report(await _viewModel.approve(), 'Draft approved.');
  }

  Future<void> _requestRevision() {
    final order = _viewModel.order!;
    final left = order.revisionsIncluded == null
        ? null
        : order.revisionsIncluded! - (order.revisionsUsed ?? 0);
    return showFormSheet(
      context,
      title: 'Ask for changes',
      message: left == null
          ? 'Uses one of the included revisions.'
          : 'Uses one of the $left revision${left == 1 ? '' : 's'} left.',
      submitLabel: 'Send feedback',
      fields: const [
        FormFieldSpec(
          key: 'feedback',
          label: 'What should change?',
          hint: 'Please show the product in the first three seconds.',
          validator: Validators.required,
          capitalization: TextCapitalization.sentences,
          maxLines: 3,
          maxLength: 1000,
        ),
      ],
      onSubmit: (values) => _viewModel.requestRevision(values['feedback']!),
    );
  }

  Future<void> _cancel() {
    final order = _viewModel.order!;
    final refund = order.lateCancelRefundPaise;
    return showFormSheet(
      context,
      title: 'Cancel this order?',
      message: switch (order.status) {
        OrderStatus.requested => 'Your booking amount is refunded in full.',
        OrderStatus.awaitingPayment => 'The creator has accepted, so the booking amount is kept.',
        _ when refund != null => 'The creator is late. You get ${money(refund)} back.',
        _ => 'Refunds follow our cancellation policy.',
      },
      submitLabel: 'Cancel order',
      fields: const [
        FormFieldSpec(
          key: 'note',
          label: 'Reason (optional)',
          validator: _optional,
          capitalization: TextCapitalization.sentences,
          maxLines: 2,
          maxLength: 300,
        ),
      ],
      onSubmit: (values) => _viewModel.cancel(values['note']),
    );
  }

  Future<void> _review() {
    var rating = 5;
    return showFormSheet(
      context,
      title: 'Rate the creator',
      message: 'Your review helps other brands. Shown with your first name.',
      submitLabel: 'Post review',
      header: StatefulBuilder(
        builder: (context, setState) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var star = 1; star <= 5; star++)
              IconButton(
                tooltip: '$star star${star == 1 ? '' : 's'}',
                onPressed: () => setState(() => rating = star),
                icon: Icon(
                  Icons.star_rounded,
                  size: 36,
                  color: star <= rating ? const Color(0xFFF59E0B) : context.colors.disabled,
                ),
              ),
          ],
        ),
      ),
      fields: const [
        FormFieldSpec(
          key: 'comment',
          label: 'Comment (optional)',
          hint: 'Great reel, delivered early.',
          validator: _optional,
          capitalization: TextCapitalization.sentences,
          maxLines: 3,
          maxLength: 1000,
        ),
      ],
      onSubmit: (values) => _viewModel.review(rating, values['comment']),
    );
  }

  Future<void> _openDispute() {
    var reason = DisputeReason.notDelivered;
    return showFormSheet(
      context,
      title: 'Report a problem',
      message: 'The order pauses until our team resolves it. The other side is told.',
      submitLabel: 'Open dispute',
      header: StatefulBuilder(
        builder: (context, setState) => Wrap(
          spacing: 8,
          children: [
            for (final option in DisputeReason.values)
              ChoiceChip(
                label: Text(option.label),
                selected: option == reason,
                onSelected: (_) => setState(() => reason = option),
              ),
          ],
        ),
      ),
      fields: const [
        FormFieldSpec(
          key: 'description',
          label: 'What happened?',
          validator: Validators.required,
          capitalization: TextCapitalization.sentences,
          maxLines: 4,
          maxLength: 2000,
        ),
      ],
      onSubmit: (values) => _viewModel.openDispute(reason, values['description']!),
    );
  }

  Future<void> _addDisputeMessage() => showFormSheet(
    context,
    title: 'Add to the dispute',
    message: 'Our team and the other side see this.',
    submitLabel: 'Send',
    fields: const [
      FormFieldSpec(
        key: 'text',
        label: 'Message',
        validator: Validators.required,
        capitalization: TextCapitalization.sentences,
        maxLines: 3,
        maxLength: 2000,
      ),
    ],
    onSubmit: (values) => _viewModel.addDisputeMessage(values['text']!),
  );

  Future<void> _showReceipt(String paymentId) async {
    try {
      final receipt = await _viewModel.receipt(paymentId);
      if (!mounted) return;
      await showGlassSheet<void>(
        context,
        builder: (sheetContext) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Receipt ${shortRef(receipt.title)}', style: sheetContext.text.headlineSmall),
              if (receipt.issuedAt case final at?)
                Text(dateTime(at), style: sheetContext.text.bodyMedium.muted(sheetContext)),
              const SizedBox(height: 14),
              for (final (label, amount) in receipt.lines)
                _Row(label, money(amount)),
              if (receipt.totalPaise case final total?) ...[
                const Divider(),
                _Row('Total paid', money(total), strong: true),
              ],
              const SizedBox(height: 8),
              Text(
                'A payment receipt, not a tax invoice. GST is not charged.',
                style: sheetContext.text.bodySmall.muted(sheetContext),
              ),
            ],
          ),
        ),
      );
    } on Object catch (e) {
      if (mounted) context.showMessage(messageOf(e));
    }
  }

  Future<bool> _confirm(String title, String message, String action) => showConfirmDialog(
 context,
 icon: Icons.help_outline_rounded,
 title: title,
 message: message,
 cancelLabel: 'Not now',
 confirmLabel: action,
);

  static String? _optional(String? _) => null;

  // --------------------------------------------------------------- view

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final order = _viewModel.order;
      return Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: Text(order == null ? 'Order' : 'Order ${shortRef(order.reference)}'),
        ),
        body: AppBackground(
          child: SafeArea(
            bottom: false,
            child: ResponsiveBody(
              child: ContentSwitcher(
                loading: _viewModel.status == LoadStatus.loading,
                skeleton: const SkeletonPage(
                  children: [
                    BoneCard(lines: 5),
                    SizedBox(height: 22),
                    Bone(share: 0.24, height: 18),
                    SizedBox(height: 14),
                    BoneRowsCard(count: 2),
                  ],
                ),
                builder: (context) => _viewModel.status == LoadStatus.failed
                    ? LoadFailedView(
                        title: 'Couldn’t load this order',
                        message: _viewModel.error,
                        onRetry: _viewModel.load,
                      )
                    : RefreshIndicator(
                        onRefresh: ApiLogger.screens.onRefresh(
                          _viewModel.load,
                        ),
                        child: _body(context, order!),
                      ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: order == null ? null : _actionBar(order),
      );
    },
  );

  Widget _body(BuildContext context, Order order) {
    final (icon, tone) = serviceVisual(order.type);
    final dispute = _viewModel.dispute;
    return EntranceList(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GlossyIcon(icon, tone: tone, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TrailingRow(
                      trailing: StatusPill(
                        _isCreator
                            ? order.status.label
                            : order.status.brandLabel,
                        tone: _tone(order.status),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.serviceTitle,
                            style: context.text.titleMedium,
                          ),
                          Text(
                            _isCreator ? order.brandName : order.creatorName,
                            style: context.text.bodySmall.muted(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              NoticeBanner(
                _isCreator ? order.creatorNextStep : order.brandNextStep,
                icon: order.late ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                tone: order.late ? PillTone.red : PillTone.purple,
              ),
              const SizedBox(height: 8),
              _Row(_isCreator ? 'You earn' : 'Total', money(order.totalPaise), strong: true),
              if (!_isCreator && order.bookingPaise != null)
                _Row('Paid at booking', money(order.bookingPaise!)),
              if (!_isCreator && (order.balancePaise ?? 0) > 0)
                _Row('Balance', money(order.balancePaise!)),
              if (order.refundPaise case final refund? when !_isCreator)
                _Row('Refund', money(refund)),
              if (order.respondBy case final at? when order.status.isRequest)
                _Row('Accept by', dateTime(at)),
              if (order.payBy case final at? when order.status == OrderStatus.awaitingPayment)
                _Row('Pay by', dateTime(at)),
              if (order.deliverBy case final at?) _Row('Draft due', dateTime(at)),
              if (order.postBy case final at?) _Row('Post by', dateTime(at)),
              if (order.revisionsIncluded case final included?)
                _Row('Revisions', '${order.revisionsUsed ?? 0} of $included used'),
            ],
          ),
        ),
        if (order.requirements != null || order.links.isNotEmpty) ...[
          const SectionHeader('Brief'),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (order.requirements case final text?)
                  Text(text, style: context.text.bodyMedium),
                for (final link in order.links) _LinkRow(link, onOpen: _open),
              ],
            ),
          ),
        ],
        if (order.drafts.isNotEmpty) ...[
          const SectionHeader('Drafts'),
          for (final (i, draft) in order.drafts.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Draft ${i + 1}'
                      '${draft.submittedAt == null ? '' : ' · ${timeAgo(draft.submittedAt!)}'}',
                      style: context.text.titleMedium,
                    ),
                    if (draft.note case final note?) ...[
                      const SizedBox(height: 4),
                      Text(note, style: context.text.bodyMedium.muted(context)),
                    ],
                    if (draft.url case final url?) _LinkRow(url, onOpen: _open),
                    for (final file in draft.files)
                      TextButton.icon(
                        onPressed: () async {
                          try {
                            await _open(await _viewModel.draftFileUrl(draft, file));
                          } on Object catch (e) {
                            if (mounted) this.context.showMessage(messageOf(e));
                          }
                        },
                        icon: Icon(file.isVideo ? Icons.play_circle_rounded : Icons.image_rounded),
                        label: Text(file.name, overflow: TextOverflow.ellipsis),
                      ),
                    if (draft.feedback case final feedback?) ...[
                      const SizedBox(height: 8),
                      NoticeBanner(
                        'Changes asked: $feedback',
                        icon: Icons.edit_note_rounded,
                        tone: PillTone.amber,
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
        if (order.liveUrl case final url?) ...[
          const SectionHeader('Live post'),
          SoftCard(child: _LinkRow(url, onOpen: _open)),
        ],
        if (dispute != null) ...[
          SectionHeader(
            'Dispute · ${dispute.isOpen ? 'open' : dispute.status.replaceAll('_', ' ')}',
            actionLabel: 'Add',
            onAction: dispute.isOpen ? _addDisputeMessage : null,
          ),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dispute.reason, style: context.text.titleMedium),
                const SizedBox(height: 4),
                Text(dispute.description, style: context.text.bodyMedium),
                for (final message in dispute.messages) ...[
                  const Divider(),
                  Text(message.author, style: context.text.labelLarge),
                  Text(message.text, style: context.text.bodyMedium),
                  if (message.at case final at?)
                    Text(timeAgo(at), style: context.text.bodySmall.muted(context)),
                ],
                if (dispute.resolution case final resolution?) ...[
                  const SizedBox(height: 8),
                  NoticeBanner(resolution, icon: Icons.gavel_rounded, tone: PillTone.green),
                ],
              ],
            ),
          ),
        ],
        if (order.timeline.isNotEmpty) ...[
          const SectionHeader('Timeline'),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final event in order.timeline.reversed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 5),
                          child: Icon(Icons.circle, size: 8, color: AppColors.primary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(event.label, style: context.text.labelLarge),
                              if (event.note case final note?)
                                Text(note, style: context.text.bodySmall.muted(context)),
                            ],
                          ),
                        ),
                        if (event.at case final at?)
                          Text(shortDate(at), style: context.text.bodySmall.muted(context)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (!_isCreator && order.paymentId != null)
              OutlinedButton.icon(
                onPressed: () => _showReceipt(order.paymentId!),
                icon: const Icon(Icons.receipt_long_rounded),
                label: const Text('Booking receipt'),
              ),
            if (!_isCreator && order.balancePaymentId != null)
              OutlinedButton.icon(
                onPressed: () => _showReceipt(order.balancePaymentId!),
                icon: const Icon(Icons.receipt_long_rounded),
                label: const Text('Balance receipt'),
              ),
            if (_canDispute(order))
              TextButton.icon(
                onPressed: _openDispute,
                icon: const Icon(Icons.report_gmailerrorred_rounded),
                label: const Text('Report a problem'),
              ),
          ],
        ),
        const BottomBarSpace(),
      ],
    );
  }

  /// While work is under way, or within 7 days of completion.
  bool _canDispute(Order order) {
    if (order.hasDispute || _viewModel.dispute != null) return false;
    if (order.actions.contains(OrderAction.dispute)) return true;
    return switch (order.status) {
      OrderStatus.inProgress ||
      OrderStatus.inReview ||
      OrderStatus.revisionRequested ||
      OrderStatus.approved => true,
      OrderStatus.completed => true,
      _ => false,
    };
  }

  Widget? _actionBar(Order order) {
    final actions = _viewModel.actions;
    final busy = _viewModel.isBusy;
    final buttons = <Widget>[
      if (actions.contains(OrderAction.decline))
        OutlinedButton(onPressed: busy ? null : _decline, child: const Text('Decline')),
      if (actions.contains(OrderAction.accept))
        GradientButton(label: 'Accept', isLoading: busy, onPressed: _accept),
      if (actions.contains(OrderAction.submitDraft))
        GradientButton(
          label: order.drafts.isEmpty ? 'Submit draft' : 'Send new draft',
          trailingIcon: Icons.send_rounded,
          isLoading: busy,
          onPressed: _submitDraft,
        ),
      if (actions.contains(OrderAction.submitLiveLink))
        GradientButton(label: 'Share live link', isLoading: busy, onPressed: _submitLive),
      if (actions.contains(OrderAction.cancel))
        OutlinedButton(onPressed: busy ? null : _cancel, child: const Text('Cancel order')),
      if (actions.contains(OrderAction.requestRevision))
        OutlinedButton(
          onPressed: busy ? null : _requestRevision,
          child: const Text('Ask for changes'),
        ),
      if (actions.contains(OrderAction.approve))
        GradientButton(label: 'Approve', isLoading: busy, onPressed: _approve),
      if (actions.contains(OrderAction.payBalance))
        GradientButton(
          label: order.balancePaise == null
              ? 'Pay balance'
              : 'Pay ${money(order.balancePaise!)}',
          isLoading: busy,
          onPressed: _payBalance,
        ),
      if (!_isCreator &&
          !order.hasReview &&
          (actions.contains(OrderAction.review) ||
              (actions.isEmpty && order.status == OrderStatus.completed)))
        GradientButton(label: 'Rate the creator', isLoading: busy, onPressed: _review),
    ];
    if (buttons.isEmpty) return null;
    return BottomActionBar(
      child: EqualRow(gap: 10, buttons: true, children: buttons),
    );
  }

  static PillTone _tone(OrderStatus status) => switch (status) {
    OrderStatus.requested || OrderStatus.inReview || OrderStatus.awaitingPayment =>
      PillTone.amber,
    OrderStatus.inProgress || OrderStatus.revisionRequested || OrderStatus.approved =>
      PillTone.purple,
    OrderStatus.completed => PillTone.green,
    OrderStatus.declined || OrderStatus.cancelled || OrderStatus.disputed => PillTone.red,
  };
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: context.text.bodyMedium.muted(context)),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: strong ? context.text.titleMedium : context.text.titleSmall,
        ),
      ],
    ),
  );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow(this.link, {required this.onOpen});

  final String link;
  final ValueChanged<Uri> onOpen;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(link);
    return TextButton.icon(
      style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
      onPressed: uri == null ? null : () => onOpen(uri),
      icon: const Icon(Icons.link_rounded, size: 18),
      label: Text(link, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
