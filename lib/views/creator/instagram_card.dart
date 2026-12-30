import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_profile.dart';
import '../../models/instagram_link.dart';
import '../../models/social_platform.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/adaptive_rows.dart';
import '../../widgets/app_bar_actions.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/social_icon.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import 'instagram_connect_screen.dart';
import 'instagram_details_screen.dart';

/// The creator's Instagram connection at a glance: the account, its status
/// and three headline numbers. The rest is on [InstagramDetailsScreen].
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

  @override
  Widget build(BuildContext context) {
    final status = viewModel.instagram;
    final connected = status?.connected ?? false;
    final hint = _hint(status);
    final footnote = [
      if (status?.isDemo ?? false) 'Dev mode · Demo account',
      if (connected)
        if (status!.lastSyncedAt case final date?)
          'Updated ${timeAgo(date).toLowerCase()}',
    ].join(' · ');
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ExcludeSemantics(
                child: SocialIcon(SocialPlatform.instagram, size: 40),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TrailingRow(
                  trailing: connected
                      ? TextButton(
                          onPressed: () => context.push<void>(
                            InstagramDetailsScreen(viewModel: viewModel),
                          ),
                          style: tonalButton(context),
                          child: const Text('View Details'),
                        )
                      : GradientButton(
                          label: status?.needsReconnect ?? false
                              ? 'Reconnect'
                              : 'Connect',
                          compact: true,
                          isLoading: viewModel.isInstagramBusy,
                          onPressed: () => _connect(context),
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        connected && status?.username != null
                            ? '@${status!.username}'
                            : [
                                'Instagram',
                                if (!connected)
                                  '${compactCount(viewModel.profile.followers)} '
                                      'followers',
                              ].join(' · '),
                        maxLines: connected ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleSmall,
                      ),
                      if (status != null) ...[
                        const SizedBox(height: 5),
                        InstagramStatusPill(status),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (connected) _Headline(status!),
          for (final line in [hint, footnote])
            if (line.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(line, style: context.text.bodySmall.muted(context)),
            ],
        ],
      ),
    );
  }

  /// What the creator should know before connecting.
  static String _hint(InstagramStatus? status) {
    if (status == null) return 'Show brands your real reach.';
    if (status.connected) return '';
    if (status.needsReconnect) {
      return 'The connection ended. Brands can’t find you until you connect '
          'again.';
    }
    return switch (status.verification) {
      VerificationStatus.none || VerificationStatus.rejected => status.summary,
      _ => '',
    };
  }
}

/// Where the connection stands, in a word or two.
class InstagramStatusPill extends StatelessWidget {
  const InstagramStatusPill(this.status, {super.key});

  final InstagramStatus status;

  @override
  Widget build(BuildContext context) {
    if (status.needsReconnect) {
      return const StatusPill(
        'Connection ended',
        tone: PillTone.red,
        icon: Icons.link_off_rounded,
      );
    }
    return switch (status.verification) {
      VerificationStatus.pending => const StatusPill(
        'Pending approval',
        tone: PillTone.amber,
        icon: Icons.schedule_rounded,
      ),
      VerificationStatus.rejected => const StatusPill(
        'Not approved',
        tone: PillTone.red,
        icon: Icons.error_rounded,
      ),
      _ when status.connected => const StatusPill(
        'Connected',
        tone: PillTone.green,
        icon: Icons.check_circle_rounded,
      ),
      VerificationStatus.approved => const StatusPill(
        'Verified',
        tone: PillTone.green,
        icon: Icons.verified_rounded,
      ),
      VerificationStatus.none => const StatusPill('Not connected'),
    };
  }
}

/// Followers, posts and engagement side by side. Those the API leaves out
/// are not shown.
class _Headline extends StatelessWidget {
  const _Headline(this.status);

  final InstagramStatus status;

  @override
  Widget build(BuildContext context) {
    final numbers = [
      if (status.followers case final n?) (compactCount(n), 'Followers'),
      if (status.mediaCount case final n?) (compactCount(n), 'Posts'),
      if (status.engagementRate case final rate?)
        ('${rate.toStringAsFixed(2)}%', 'Engagement'),
    ];
    if (numbers.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: context.colors.field,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.outline),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (final (i, (value, label)) in numbers.indexed) ...[
              if (i > 0) const VerticalDivider(width: 1, indent: 4, endIndent: 4),
              Expanded(
                child: MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(value, style: context.text.titleMedium),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: context.text.labelSmall.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
