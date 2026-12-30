import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/creator_profile.dart';
import '../../models/social_platform.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../widgets/adaptive_rows.dart';
import '../../widgets/app_background.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/motion.dart';
import '../../widgets/section_header.dart';
import '../../widgets/social_icon.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import '../buyer/creator_profile_tabs.dart';
import 'instagram_card.dart';
import 'instagram_connect_screen.dart';

/// Everything about the connected Instagram account: its numbers, its recent
/// posts, and the buttons to update or disconnect it.
class InstagramDetailsScreen extends StatelessWidget {
  const InstagramDetailsScreen({super.key, required this.viewModel});

  final CreatorViewModel viewModel;

  Future<void> _sync(BuildContext context) async {
    final error = await viewModel.syncInstagram();
    if (context.mounted) {
      context.showMessage(error ?? 'Your Instagram numbers are up to date.');
    }
  }

  /// Goes back to the profile once there is nothing left to show here.
  Future<void> _disconnect(BuildContext context) async {
    await disconnectInstagram(context, viewModel.disconnectInstagram);
    if (context.mounted && !(viewModel.instagram?.connected ?? false)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: AppBar(title: const Text('Instagram details')),
    body: AppBackground(
      child: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => RefreshIndicator(
              onRefresh: ApiLogger.screens.onRefresh(viewModel.refreshInstagram),
              color: context.colors.accent,
              child: EntranceList(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  MediaQuery.paddingOf(context).bottom + 24,
                ),
                children: _content(context),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _content(BuildContext context) {
    final status = viewModel.instagram;
    // It can end while the page is open.
    if (status == null || !status.connected) {
      return [InstagramCard(viewModel: viewModel)];
    }
    final busy = viewModel.isInstagramBusy;
    String? count(int? value) => value == null ? null : compactCount(value);
    final overview = [
      _Stat('Followers', count(status.followers), Icons.group_rounded, IconTone.purple),
      _Stat('Posts', count(status.mediaCount), Icons.grid_on_rounded, IconTone.blue),
      _Stat(
        'Engagement',
        status.engagementRate == null
            ? null
            : '${status.engagementRate!.toStringAsFixed(2)}%',
        Icons.trending_up_rounded,
        IconTone.green,
      ),
      _Stat('Avg. likes', count(status.averageLikes), Icons.favorite_rounded, IconTone.pink),
    ].where((s) => s.value != null).toList();
    final insights = [
      _Stat('Reach', count(status.reach), Icons.podcasts_rounded, IconTone.purple),
      _Stat('Views', count(status.views), Icons.visibility_rounded, IconTone.blue),
      _Stat('Accounts engaged', count(status.accountsEngaged), Icons.how_to_reg_rounded, IconTone.green),
      _Stat('Interactions', count(status.interactions), Icons.touch_app_rounded, IconTone.orange),
    ].where((s) => s.value != null).toList();
    return [
      _AccountCard(status),
      if (status.verification == VerificationStatus.pending) ...[
        const SizedBox(height: 12),
        const NoticeBanner(
          'Our team is reviewing your account. This usually takes 1–2 '
          'working days.',
          icon: Icons.schedule_rounded,
          tone: PillTone.amber,
        ),
      ] else if (status.verification == VerificationStatus.rejected) ...[
        const SizedBox(height: 12),
        const NoticeBanner(
          'Our team didn’t approve this account. Ask for a manual check in '
          'Account setup.',
          icon: Icons.error_rounded,
          tone: PillTone.red,
        ),
      ],
      if (overview.isNotEmpty) ...[
        const SectionHeader('Overview'),
        _StatGrid(overview),
      ],
      if (insights.isNotEmpty) ...[
        const SectionHeader('Last 28 days'),
        _StatGrid(insights),
      ],
      if (status.posts.isNotEmpty) ...[
        const SectionHeader('Recent posts'),
        PortfolioGrid(status.posts),
      ],
      const SizedBox(height: 20),
      EqualRow(
        buttons: true,
        children: [
          OutlinedButton.icon(
            onPressed: busy ? null : () => _disconnect(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(64, 48),
              foregroundColor: context.colors.error,
            ),
            icon: const Icon(Icons.link_off_rounded, size: 18),
            label: const Text('Disconnect'),
          ),
          GradientButton(
            label: 'Update numbers',
            height: 48,
            isLoading: busy,
            onPressed: () => _sync(context),
          ),
        ],
      ),
      if (status.isDemo) ...[
        const SizedBox(height: 14),
        Text(
          'Development mode: this uses a demo Instagram account.',
          textAlign: TextAlign.center,
          style: context.text.bodySmall.muted(context),
        ),
      ],
    ];
  }
}

/// Who the account belongs to and when its numbers were last read.
class _AccountCard extends StatelessWidget {
  const _AccountCard(this.status);

  final InstagramStatus status;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        const ExcludeSemantics(
          child: SocialIcon(SocialPlatform.instagram, size: 52),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // A long username shrinks rather than breaking part way.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  status.username == null ? 'Instagram' : '@${status.username}',
                  style: context.text.titleMedium,
                ),
              ),
              if (status.accountLabel case final label when label.isNotEmpty)
                Text(label, style: context.text.bodySmall.muted(context)),
              if (status.lastSyncedAt case final date?)
                Text(
                  'Updated ${timeAgo(date).toLowerCase()}',
                  style: context.text.bodySmall.muted(context),
                ),
              const SizedBox(height: 6),
              InstagramStatusPill(status),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Stat {
  const _Stat(this.label, this.value, this.icon, this.tone);

  final String label;
  final String? value;
  final IconData icon;
  final IconTone tone;
}

/// Numbers in equal tiles: two in a row on phones, four where they fit, and
/// one when large text needs the room.
class _StatGrid extends StatelessWidget {
  const _StatGrid(this.stats);

  final List<_Stat> stats;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final least = MediaQuery.textScalerOf(context).scale(116);
      final fits = ((constraints.maxWidth + _gap) / (least + _gap)).floor();
      final columns = fits >= 4 ? 4 : (fits >= 2 ? 2 : 1);
      final width =
          ((constraints.maxWidth - _gap * (columns - 1)) / columns)
              .floorToDouble();
      return Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [
          for (final stat in stats)
            SizedBox(width: width, child: _tile(context, stat)),
        ],
      );
    },
  );

  Widget _tile(BuildContext context, _Stat stat) => MergeSemantics(
    child: SoftCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          GlossyIcon(stat.icon, tone: stat.tone, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _line(context, 24, stat.value!, context.text.titleLarge),
                _line(
                  context,
                  17,
                  stat.label,
                  context.text.bodySmall.muted(context),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  /// One line that shrinks to fit but keeps its [height], so every tile is
  /// as tall as the next.
  Widget _line(
    BuildContext context,
    double height,
    String text,
    TextStyle? style,
  ) => SizedBox(
    height: MediaQuery.textScalerOf(context).scale(height),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(text, style: style),
    ),
  );
}
