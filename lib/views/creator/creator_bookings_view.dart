import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/status_widgets.dart';
import 'booking_card.dart';
import 'creator_sheets.dart';

class CreatorBookingsView extends StatelessWidget {
  const CreatorBookingsView({super.key, required this.viewModel});

  final CreatorViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final tab = viewModel.bookingTab;
    final bookings = viewModel.bookingsIn(tab);
    return TabPage(
      title: 'Bookings',
      onRefresh: viewModel.refresh,
      children: [
        SegmentedTabs<BookingTab>(
          values: BookingTab.values,
          selected: tab,
          labelOf: (tab) => tab.label,
          onSelected: viewModel.showBookingTab,
        ),
        const SizedBox(height: 12),
        if (bookings.isEmpty)
          EmptyState(
            title: switch (tab) {
              BookingTab.requests => 'No new requests',
              BookingTab.active => 'Nothing in progress',
              BookingTab.history => 'No past bookings',
            },
            message: 'More services give brands more ways to book you.',
            asset: AppAssets.bookingEmpty,
            visibleWidth: 0.67,
            actionLabel: 'Add a service',
            onAction: () => showAddServiceSheet(context, viewModel),
          ),
        for (final order in bookings)
          BookingCard(
            key: ValueKey(order.id),
            order: order,
            viewModel: viewModel,
          ),
      ],
    );
  }
}
