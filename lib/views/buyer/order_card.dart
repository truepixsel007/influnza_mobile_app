import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../widgets/soft_card.dart';

/// Order summary with its place on the paid → draft → live → done path.
class OrderCard extends StatelessWidget {
  const OrderCard(this.order, {super.key, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  static const _stages = ['Booked', 'Draft', 'Live', 'Done'];

  bool get _stopped =>
      order.status == OrderStatus.declined || order.status == OrderStatus.cancelled;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SoftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.campaignTitle ?? order.serviceTitle,
                      style: context.text.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        shortRef(order.reference),
                        order.creatorName,
                        if (order.dueDate case final due?) shortDate(due),
                      ].join(' · '),
                      style: context.text.bodySmall.muted(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(money(order.totalPaise), style: context.text.titleLarge),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label: 'Status: ${order.status.brandLabel}',
            excludeSemantics: true,
            child: Row(
              children: [
                for (final (i, label) in _stages.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _StageSegment(
                      label: label,
                      reached: !_stopped && i <= order.status.stage,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            order.brandNextStep,
            style: context.text.labelMedium?.copyWith(
              color: order.status == OrderStatus.completed
                  ? context.colors.success
                  : _stopped
                  ? context.colors.muted
                  : context.colors.accent,
            ),
          ),
        ],
      ),
    ),
  );
}

class _StageSegment extends StatelessWidget {
  const _StageSegment({required this.label, required this.reached});

  final String label;
  final bool reached;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        height: 6,
        decoration: BoxDecoration(
          color: reached ? null : context.colors.lavender,
          gradient: reached
              ? const LinearGradient(
                  colors: [AppColors.primary, AppColors.pink],
                )
              : null,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(height: 5),
      Text(
        label,
        maxLines: 1,
        style: context.text.bodySmall
            ?.copyWith(
              fontSize: 11,
              color: reached ? context.colors.ink : context.colors.muted,
            )
            .weight(reached ? FontWeight.w700 : FontWeight.w500),
      ),
    ],
  );
}
