import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import '../orders/order_detail_screen.dart';
import 'creator_sheets.dart';
import '../../widgets/adaptive_rows.dart';

/// An order the creator received, with whatever they can do next.
class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.order, required this.viewModel});

  final Order order;
  final CreatorViewModel viewModel;

  PillTone get _tone => switch (order.status) {
    OrderStatus.requested || OrderStatus.inReview || OrderStatus.awaitingPayment =>
      PillTone.amber,
    OrderStatus.inProgress || OrderStatus.revisionRequested || OrderStatus.approved =>
      PillTone.purple,
    OrderStatus.completed => PillTone.green,
    OrderStatus.declined || OrderStatus.cancelled || OrderStatus.disputed => PillTone.red,
  };

  Future<void> _accept(BuildContext context) async {
    final error = await viewModel.respond(order.id, accept: true);
    if (!context.mounted) return;
    context.showMessage(
      error ?? '${order.brandName} accepted. Find it under Active.',
    );
  }

  void _open(BuildContext context) => context.push<void>(
    OrderDetailScreen(
      orderId: order.id,
      initial: order,
      onChanged: viewModel.replaceOrder,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = serviceVisual(order.type);
    final busy = viewModel.isBusy(order.id);
    final actions = order.likelyActions;
    final due = order.dueDate;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        onTap: () => _open(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlossyIcon(icon, tone: tone, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: TrailingRow(
                    alignTop: true,
                    trailing: StatusPill(order.status.label, tone: _tone),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.brandName, style: context.text.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          [
                            order.serviceTitle,
                            money(order.totalPaise),
                            if (due != null && !order.status.isRequest)
                              'Due ${shortDate(due)}',
                          ].join(' · '),
                          style: context.text.bodySmall.muted(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (order.status.isRequest) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 16, color: context.colors.accentPink),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      order.respondBy == null
                          ? 'Reply within 48 hours of booking'
                          : timeLeft(order.respondBy!),
                      style: context.text.labelMedium?.copyWith(color: context.colors.accentPink),
                    ),
                  ),
                ],
              ),
            ] else if (order.late) ...[
              const SizedBox(height: 10),
              const NoticeBanner(
                'You’ve missed the date. Deliver now to avoid a cancellation.',
                icon: Icons.warning_amber_rounded,
                tone: PillTone.red,
              ),
            ],
            if (actions.contains(OrderAction.accept)) ...[
              const SizedBox(height: 10),
              EqualRow(
                buttons: true,
                children: [
                  OutlinedButton(
                    style: compactOutlined,
                    onPressed: busy
                        ? null
                        : () => showDeclineSheet(context, viewModel, order),
                    child: const Text('Decline'),
                  ),
                  GradientButton(
                    label: 'Accept',
                    height: 44,
                    isLoading: busy,
                    onPressed: () => _accept(context),
                  ),
                ],
              ),
            ] else if (actions.contains(OrderAction.submitDraft)) ...[
              const SizedBox(height: 10),
              GradientButton(
                label: order.drafts.isEmpty ? 'Submit draft' : 'Send new draft',
                height: 44,
                trailingIcon: Icons.send_rounded,
                isLoading: busy,
                onPressed: () => showSubmitDraftSheet(context, viewModel, order: order),
              ),
            ] else if (actions.contains(OrderAction.submitLiveLink)) ...[
              const SizedBox(height: 10),
              GradientButton(
                label: 'Share live link',
                height: 44,
                trailingIcon: Icons.link_rounded,
                isLoading: busy,
                onPressed: () => showLiveLinkSheet(context, viewModel, order),
              ),
            ] else if (!order.status.isClosed) ...[
              const SizedBox(height: 8),
              Text(order.creatorNextStep, style: context.text.labelMedium?.copyWith(color: context.colors.accent)),
            ],
          ],
        ),
      ),
    );
  }
}
