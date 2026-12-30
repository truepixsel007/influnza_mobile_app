import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_listing.dart';
import '../../models/creator_profile.dart';
import '../../models/service_offering.dart';
import '../../models/user_role.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/app_version_label.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/section_header.dart';
import '../../widgets/social_icon.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_widgets.dart';
import '../../widgets/theme_switch.dart';
import '../about/about_screen.dart';
import '../auth/sign_out.dart';
import '../earnings/earnings_screen.dart';
import '../support/contact_sheet.dart';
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
    return TabPage(
      title: 'Profile',
      onRefresh: viewModel.refresh,
      children: [
        ProfileCard(
          onEdit: () => _editProfile(context),
          avatar: CreatorAvatar.forId(profile.id),
          name: profile.name.isNotEmpty
              ? profile.name
              : (user?.name ?? 'Creator'),
          detail: [
            if (profile.city.isNotEmpty) profile.city,
            '${ratingLabel(profile.rating)} rating',
            if (profile.engagementRate != null)
              '${profile.engagementRate!.toStringAsFixed(1)}% engagement',
          ].join(' · '),
          extra: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final niche in profile.niches) StatusPill(niche.label),
              StatusPill(
                profile.status.label,
                tone: _statusTone(profile.status),
                icon: profile.status == ProfileStatus.approved
                    ? Icons.verified_rounded
                    : Icons.hourglass_top_rounded,
              ),
            ],
          ),
        ),
        // The connected Instagram account shows its own numbers below.
        if (SocialStatsCard.showsFor(profile.socials) &&
            !(viewModel.instagram?.connected ?? false)) ...[
          const SizedBox(height: 12),
          SocialStatsCard(profile.socials),
        ],
        const SizedBox(height: 12),
        InstagramCard(viewModel: viewModel),
        SectionHeader(
          'My services',
          actionLabel: 'Add',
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (final (i, service) in services.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _ServiceRow(service, viewModel: viewModel),
                ],
              ],
            ),
          ),
        const SizedBox(height: 12),
        const DarkModeCard(),
        const SizedBox(height: 12),
        MenuCard([
          MenuItem(
            Icons.verified_user_rounded,
            IconTone.green,
            profile.status == ProfileStatus.approved
                ? 'Account setup'
                : 'Finish setup',
            onSetup,
          ),
          MenuItem(
            Icons.payments_rounded,
            IconTone.orange,
            'Earnings and payouts',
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
            IconTone.orange,
            'Booking history',
            onOpenHistory,
          ),
          MenuItem(
            Icons.support_agent_rounded,
            IconTone.blue,
            'Contact support',
            () => showContactSheet(context),
          ),
          MenuItem(
            Icons.info_rounded,
            IconTone.green,
            'About us',
            () => context.push<void>(const AboutScreen(role: UserRole.creator)),
          ),
          MenuItem(
            Icons.logout_rounded,
            IconTone.pink,
            'Sign out',
            () => signOut(context),
          ),
        ]),
        const AppVersionLabel(),
      ],
    );
  }
}

enum _ServiceAction { edit, pause, resume, archive }

/// A service with its actions in plain view under it: Edit, Pause or
/// Resume, and Remove.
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
    void Function()? run(_ServiceAction action) =>
        busy ? null : () => _run(context, action);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlossyIcon(icon, tone: tone, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: TrailingRow(
                  trailing: Text(
                    money(service.pricePaise),
                    style: context.text.titleMedium,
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
                      Text(
                        [
                          if (service.deliveryDays != null)
                            dayCount(service.deliveryDays!),
                          if (!service.isActive) service.status.label,
                        ].join(' · '),
                        style: context.text.bodySmall.muted(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Lined up under the title, past the icon. On a narrow screen or
          // with large text, the buttons wrap onto a second line.
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    children: [
                      _RowAction(
                        label: 'Edit',
                        icon: Icons.edit_rounded,
                        onPressed: run(_ServiceAction.edit),
                      ),
                      if (service.isActive)
                        _RowAction(
                          label: 'Pause',
                          icon: Icons.pause_circle_outline_rounded,
                          onPressed: run(_ServiceAction.pause),
                        )
                      else
                        _RowAction(
                          label: 'Resume',
                          icon: Icons.play_circle_outline_rounded,
                          onPressed: run(_ServiceAction.resume),
                        ),
                      _RowAction(
                        label: 'Remove',
                        icon: Icons.delete_outline_rounded,
                        destructive: true,
                        onPressed: run(_ServiceAction.archive),
                      ),
                    ],
                  ),
                ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small labelled action under a list row.
class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: destructive ? context.colors.error : context.colors.accent,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      minimumSize: const Size(0, 40),
      visualDensity: VisualDensity.compact,
      textStyle: context.text.labelLarge,
    ),
    icon: Icon(icon, size: 18),
    label: Text(label),
  );
}
