import 'package:flutter/material.dart';

import '../../viewmodels/creator_view_model.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/segmented_tabs.dart';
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
            key: ValueKey(tab),
            scene: EmptyScene.bookings,
            title: switch (tab) {
              BookingTab.requests => 'No new requests',
              BookingTab.active => 'Nothing in progress',
              BookingTab.history => 'No past bookings',
            },
            message: switch (tab) {
              BookingTab.requests =>
                'Booking requests from brands land here. More services give '
                    'brands more ways to book you.',
              BookingTab.active =>
                'Bookings you accept move here, with what to do next and when.',
              BookingTab.history =>
                'Finished and declined bookings are kept here.',
            },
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
