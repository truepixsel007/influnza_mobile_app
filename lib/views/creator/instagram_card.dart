import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_profile.dart';
import '../../models/instagram_link.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import '../buyer/creator_profile_tabs.dart';
import 'instagram_connect_screen.dart';

/// The creator's Instagram connection, with the buttons to connect, update
/// and disconnect it.
class InstagramCard extends StatelessWidget {
  const InstagramCard({super.key, required this.viewModel});

  final CreatorViewModel viewModel;

  Future<InstagramLink?> _link(BuildContext context) async {
    try {
      return await viewModel.instagramLink();
    } on Object catch (e) {
      if (context.mounted) context.showMessage(messageOf(e));
      return null;
    }
  }

  Future<void> _connect(BuildContext context) => connectInstagram(
    context,
    link: () => _link(context),
    connectDemo: viewModel.connectDemoInstagram,
    refresh: viewModel.refreshInstagram,
  );

  Future<void> _sync(BuildContext context) async {
    final error = await viewModel.syncInstagram();
    if (context.mounted) {
      context.showMessage(error ?? 'Your Instagram numbers are up to date.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = viewModel.instagram;
    final connected = status?.connected ?? false;
    final busy = viewModel.isInstagramBusy;
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GlossyIcon(
                Icons.photo_camera_rounded,
                tone: IconTone.pink,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      connected && status?.username != null
                          ? '@${status!.username}'
                          : 'Instagram',
                      style: context.text.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _detail(status),
                      style: context.text.bodySmall.muted(context),
                    ),
                  ],
                ),
              ),
              if (connected)
                const StatusPill(
                  'Connected',
                  tone: PillTone.green,
                  icon: Icons.check_circle_rounded,
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (connected) ...[
            if (status!.verification == VerificationStatus.pending)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Our team is reviewing your account. This usually takes 1–2 '
                  'working days.',
                  style: context.text.bodySmall.muted(context),
                ),
              ),
            _Numbers(status),
            if (status.posts.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Recent posts', style: context.text.titleSmall),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: status.posts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) =>
                      SizedBox(width: 108, child: PortfolioTile(status.posts[i])),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: busy ? null : () => _sync(context),
                  icon: const Icon(Icons.sync_rounded, size: 18),
                  label: const Text('Update numbers'),
                ),
                TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => disconnectInstagram(
                          context,
                          viewModel.disconnectInstagram,
                        ),
                  style: TextButton.styleFrom(
                    foregroundColor: context.colors.error,
                  ),
                  icon: const Icon(Icons.link_off_rounded, size: 18),
                  label: const Text('Disconnect'),
                ),
              ],
            ),
          ] else
            GradientButton(
              label: status?.needsReconnect ?? false
                  ? 'Connect again'
                  : 'Connect Instagram',
              compact: true,
              isLoading: busy,
              onPressed: () => _connect(context),
            ),
          if (status?.isDemo ?? false) ...[
            const SizedBox(height: 8),
            Text(
              'Development mode: this uses a demo Instagram account.',
              style: context.text.bodySmall.muted(context),
            ),
          ],
        ],
      ),
    );
  }

  static String _detail(InstagramStatus? status) {
    if (status == null) return 'Show brands your real reach.';
    if (status.needsReconnect) {
      return 'The connection ended. Brands can’t find you until you connect '
          'again.';
    }
    if (!status.connected) return status.summary;
    return [
      if (status.accountLabel case final label when label.isNotEmpty) label,
      if (status.lastSyncedAt case final date?)
        'updated ${timeAgo(date).toLowerCase()}',
    ].join(' · ');
  }
}

/// The account's numbers, as on the website. Those the API leaves out are
/// not shown.
class _Numbers extends StatelessWidget {
  const _Numbers(this.status);

  final InstagramStatus status;

  @override
  Widget build(BuildContext context) {
    String? count(int? value) => value == null ? null : compactCount(value);
    final numbers = [
      for (final (label, value) in [
        ('Followers', count(status.followers)),
        ('Posts', count(status.mediaCount)),
        ('Engagement', status.engagementRate?.toStringAsFixed(2)),
        ('Avg. likes', count(status.averageLikes)),
        ('Reach (28 days)', count(status.reach)),
        ('Views', count(status.views)),
        ('Accounts engaged', count(status.accountsEngaged)),
        ('Interactions', count(status.interactions)),
      ])
        if (value != null) (label, label == 'Engagement' ? '$value%' : value),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // Two in a row when large text would not fit four.
        final fits = constraints.maxWidth >= MediaQuery.textScalerOf(context).scale(270);
        final columns = fits ? 4 : 2;
        const gap = 6.0;
        final width = ((constraints.maxWidth - gap * (columns - 1)) / columns)
            .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: 12,
          children: [
            for (final (label, value) in numbers)
              SizedBox(
                width: width,
                child: MergeSemantics(
                  child: Column(
                    children: [
                      Text(value, style: context.text.titleMedium),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: context.text.labelSmall.muted(context),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
