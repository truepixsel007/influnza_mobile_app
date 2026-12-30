import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_listing.dart';
import '../../models/creator_profile.dart';
import '../../models/service_offering.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/section_header.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_widgets.dart';
import '../../widgets/theme_switch.dart';
import '../earnings/earnings_screen.dart';
import 'creator_settings_screen.dart';
import 'creator_sheets.dart';
import 'instagram_card.dart';
import 'profile_sheet.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/adaptive_rows.dart';

class CreatorProfileView extends StatelessWidget {
  const CreatorProfileView({
    super.key,
    required this.viewModel,
    required this.onSetup,
    required this.onOpenApplications,
    required this.onOpenHistory,
  });

  /// Between any two cards.
  static const _gap = SizedBox(height: 14);

  final CreatorViewModel viewModel;
  final VoidCallback onSetup;
  final VoidCallback onOpenApplications;
  final VoidCallback onOpenHistory;

  PillTone _statusTone(ProfileStatus status) => switch (status) {
    ProfileStatus.approved => PillTone.green,
    ProfileStatus.pendingReview || ProfileStatus.draft => PillTone.amber,
    _ => PillTone.red,
  };

  Future<void> _editProfile(BuildContext context) async {
    final catalog = AppScope.of(context).catalog;
    try {
      await catalog.catalog();
    } on Object catch (e) {
      if (context.mounted) context.showMessage(messageOf(e));
      return;
    }
    if (!context.mounted) return;
    final saved = await showProfileSheet(
      context,
      catalog: catalog.cached,
      profile: viewModel.profile,
      onSave: viewModel.saveProfile,
    );
    if (saved && context.mounted) context.showMessage('Profile saved.');
  }

  @override
  Widget build(BuildContext context) {
    final profile = viewModel.profile;
    final user = AppScope.of(context).session.user;
    final services = viewModel.services
        .where((s) => s.status != ServiceStatus.archived)
        .toList();
    final approved = profile.status == ProfileStatus.approved;
    return TabPage(
      title: 'Profile',
      // Shifted so the gear itself, not its touch area, meets the margin.
      action: Transform.translate(
        offset: const Offset(8, 0),
        child: IconButton(
          tooltip: 'Settings',
          style: headerIconStyle,
          onPressed: () => context.push<void>(const CreatorSettingsScreen()),
          icon: Icon(
            Icons.settings_outlined,
            size: 24,
            color: context.colors.navIdle,
          ),
        ),
      ),
      onRefresh: viewModel.refresh,
      children: [
        ProfileCard(
          onEdit: () => _editProfile(context),
          avatar: CreatorAvatar.forId(profile.id),
          verified: approved,
          live: profile.isListed,
          name: profile.name.isNotEmpty
              ? profile.name
              : (user?.name ?? 'Creator'),
          detail: [
            if (profile.city.isNotEmpty) profile.city,
            profile.rating == null
                ? 'No ratings yet'
                : '${ratingLabel(profile.rating)} rating',
          ].join(' · '),
          extra: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final niche in profile.niches)
                StatusPill(niche.label, dense: true),
              StatusPill(
                approved ? 'Profile Approved' : profile.status.label,
                dense: true,
                tone: _statusTone(profile.status),
                icon: approved
                    ? Icons.check_circle_rounded
                    : Icons.hourglass_top_rounded,
              ),
            ],
          ),
        ),
        _gap,
        InstagramCard(viewModel: viewModel),
        SectionHeader(
          'My Services',
          actionLabel: 'Add New',
          actionIcon: Icons.add_rounded,
          onAction: () => showAddServiceSheet(context, viewModel),
        ),
        if (services.isEmpty)
          EmptyNote(
            'Add a service so brands can book you.',
            icon: Icons.add_rounded,
            onTap: () => showAddServiceSheet(context, viewModel),
          )
        else
          SoftCard(
            padding: const EdgeInsets.fromLTRB(14, 2, 4, 2),
            child: Column(
              children: [
                for (final (i, service) in services.indexed) ...[
                  if (i > 0) const Divider(height: 1, endIndent: 10),
                  _ServiceRow(service, viewModel: viewModel),
                ],
              ],
            ),
          ),
        _gap,
        MenuCard(
          header: const DarkModeRow(),
          [
            MenuItem(
              Icons.verified_user_rounded,
              IconTone.green,
              approved ? 'Account setup' : 'Finish setup',
              onSetup,
            ),
            MenuItem(
              Icons.payments_rounded,
              IconTone.orange,
              'Earnings & payouts',
              () => context.push<void>(const EarningsScreen()),
            ),
            MenuItem(
              Icons.assignment_turned_in_rounded,
              IconTone.blue,
              'My applications',
              onOpenApplications,
            ),
            MenuItem(
              Icons.history_rounded,
              IconTone.purple,
              'Booking history',
              onOpenHistory,
            ),
          ],
        ),
      ],
    );
  }
}

enum _ServiceAction { edit, pause, resume, archive }

/// A service with its price and status. Edit, Pause or Resume, and Remove
/// are in the menu at the end.
class _ServiceRow extends StatelessWidget {
  const _ServiceRow(this.service, {required this.viewModel});

  final ServiceOffering service;
  final CreatorViewModel viewModel;

  Future<bool> _confirmRemove(BuildContext context) => showConfirmDialog(
 context,
 icon: Icons.delete_outline_rounded,
 title: 'Remove this service?',
 message: 'Brands will no longer see or book it.',
 cancelLabel: 'Keep it',
 confirmLabel: 'Remove',
 destructive: true,
);

  Future<void> _run(BuildContext context, _ServiceAction action) async {
    final String? error;
    switch (action) {
      case _ServiceAction.edit:
        await showAddServiceSheet(context, viewModel, editing: service);
        return;
      case _ServiceAction.pause:
        error = await viewModel.setServicePaused(service, paused: true);
      case _ServiceAction.resume:
        error = await viewModel.setServicePaused(service, paused: false);
      case _ServiceAction.archive:
        if (!await _confirmRemove(context) || !context.mounted) return;
        error = await viewModel.archiveService(service);
    }
    if (!context.mounted) return;
    context.showMessage(
      error ??
          switch (action) {
            _ServiceAction.pause => 'Paused. Brands can’t book it for now.',
            _ServiceAction.resume => 'Brands can book it again.',
            _ => 'Service removed.',
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = serviceVisual(service.type);
    final busy = viewModel.isBusy(service.id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          GlossyIcon(icon, tone: tone, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: TrailingRow(
              trailing: StatusPill(
                service.status.label,
                tone: service.isActive ? PillTone.green : PillTone.amber,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title.isNotEmpty
                        ? service.title
                        : service.category.name,
                    style: context.text.titleMedium,
                  ),
                  if (service.deliveryDays case final days?)
                    Text(
                      '${dayCount(days)} delivery',
                      style: context.text.bodySmall.muted(context),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    money(service.pricePaise),
                    style: context.text.titleSmall?.weight(FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          SizedBox.square(
            dimension: 44,
            child: busy
                ? const Center(
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : _menu(context),
          ),
        ],
      ),
    );
  }

  Widget _menu(BuildContext context) => PopupMenuButton<_ServiceAction>(
    tooltip: 'Service options',
    padding: EdgeInsets.zero,
    icon: Icon(Icons.more_vert_rounded, color: context.colors.navIdle),
    color: context.colors.surface,
    position: PopupMenuPosition.under,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.field),
    ),
    onSelected: (action) => _run(context, action),
    itemBuilder: (context) => [
      _item(context, _ServiceAction.edit, 'Edit', Icons.edit_rounded),
      if (service.isActive)
        _item(
          context,
          _ServiceAction.pause,
          'Pause',
          Icons.pause_circle_outline_rounded,
        )
      else
        _item(
          context,
          _ServiceAction.resume,
          'Resume',
          Icons.play_circle_outline_rounded,
        ),
      _item(
        context,
        _ServiceAction.archive,
        'Remove',
        Icons.delete_outline_rounded,
        destructive: true,
      ),
    ],
  );

  PopupMenuItem<_ServiceAction> _item(
    BuildContext context,
    _ServiceAction action,
    String label,
    IconData icon, {
    bool destructive = false,
  }) {
    final color = destructive ? context.colors.error : context.colors.ink;
    return PopupMenuItem(
      value: action,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              label,
              style: context.text.labelLarge?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
