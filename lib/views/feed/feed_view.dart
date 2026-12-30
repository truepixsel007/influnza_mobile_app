import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/feed.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/feed_view_model.dart';
import '../../widgets/campaign_widgets.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/motion.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_widgets.dart';

/// The two sides of the first tab.
enum HomeSection {
  feed('Feed'),
  overview('Overview');

  const HomeSection(this.label);

  final String label;
}

class HomeSectionTabs extends StatelessWidget {
  const HomeSectionTabs({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final HomeSection selected;
  final ValueChanged<HomeSection> onSelected;

  @override
  Widget build(BuildContext context) => SegmentedTabs<HomeSection>(
    values: HomeSection.values,
    selected: selected,
    labelOf: (section) => section.label,
    onSelected: onSelected,
  );
}

/// The feed: a row of accounts, then their posts. Brands see creators and
/// creators see brands, each with their own [cardFor].
class FeedView extends StatelessWidget {
  const FeedView({
    super.key,
    required this.viewModel,
    required this.header,
    required this.cardFor,
    required this.onRefresh,
    required this.onOpenAccount,
    this.onFinishProfile,
  });

  final FeedViewModel viewModel;

  /// What stands above the feed.
  final List<Widget> header;
  final Widget Function(FeedPost post) cardFor;
  final Future<void> Function() onRefresh;
  final ValueChanged<FeedAccount> onOpenAccount;

  /// Opens profile setup, for creators who are not listed yet.
  final VoidCallback? onFinishProfile;

  @override
  Widget build(BuildContext context) => TabPage(
    onRefresh: onRefresh,
    onNearEnd: viewModel.loadMore,
    children: [
      ...header,
      const SizedBox(height: 12),
      if (!viewModel.notListed && viewModel.accounts.isNotEmpty) ...[
        _AccountRow(
          accounts: viewModel.accounts,
          picked: viewModel.account,
          onTap: onOpenAccount,
        ),
        const SizedBox(height: 12),
      ],
      if (viewModel.isSocial) ...[
        SegmentedTabs<FeedTab>(
          values: FeedTab.values,
          selected: viewModel.tab,
          labelOf: (tab) => tab.label,
          onSelected: viewModel.showTab,
        ),
        const SizedBox(height: 12),
      ],
      ...switch (viewModel.status) {
        LoadStatus.loading => const [SkeletonCards()],
        LoadStatus.failed => [
          LoadFailedView(
            title: 'Couldn’t load the feed',
            message: viewModel.error,
            onRetry: viewModel.load,
          ),
        ],
        LoadStatus.ready => _ready(context),
      },
    ],
  );

  List<Widget> _ready(BuildContext context) {
    if (viewModel.notListed) {
      return [
        EmptyState(
          title: 'Get listed to see brands',
          message:
              'Brands and their campaigns open up once your profile is '
              'approved. Finish your setup and send it for review.',
          scene: EmptyScene.setup,
          actionLabel: 'Finish setup',
          onAction: onFinishProfile,
        ),
      ];
    }
    final posts = viewModel.posts;
    return [
      if (posts.isEmpty) _empty(),
      for (final post in posts)
        KeyedSubtree(key: ValueKey(post.id), child: cardFor(post)),
      if (viewModel.isLoadingMore)
        const SkeletonCards(count: 1)
      else if (viewModel.moreError case final error?)
        EmptyNote(
          '$error Tap to try again.',
          icon: Icons.refresh_rounded,
          onTap: viewModel.retryMore,
        ),
    ];
  }

  Widget _empty() {
    final (title, message) = switch (viewModel.tab) {
      FeedTab.following => (
        'Nothing from accounts you follow',
        'Follow ${viewModel.forCreator ? 'brands' : 'creators'} from the '
            'For you tab and their posts show up here.',
      ),
      FeedTab.saved => (
        'Nothing saved yet',
        'Tap the bookmark on a post to keep it here.',
      ),
      FeedTab.forYou when viewModel.forCreator => (
        'No brand posts right now',
        'New campaigns appear here once brands post them. Pull down to '
            'check again.',
      ),
      FeedTab.forYou => (
        'No creators yet',
        'Creators appear here once they’re listed. Pull down to check again.',
      ),
    };
    return EmptyState(
      key: ValueKey(viewModel.tab),
      scene: viewModel.forCreator ? EmptyScene.campaigns : EmptyScene.search,
      title: title,
      message: message,
    );
  }
}

/// Accounts as round pictures over their names.
class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.accounts,
    required this.picked,
    required this.onTap,
  });

  final List<FeedAccount> accounts;
  final FeedAccount? picked;
  final ValueChanged<FeedAccount> onTap;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final account in accounts)
          Semantics(
            button: true,
            selected: account.id == picked?.id,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onTap(account),
              child: SizedBox(
                width: 76,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: account.hasNew || account.id == picked?.id
                            ? AppColors.buttonGradient
                            : null,
                      ),
                      child: ClipOval(
                        child: BrandMonogram(account.name, size: 56),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Shows why an action on a post failed, if it did.
Future<void> reportFeedError(
  BuildContext context,
  Future<String?> action,
) async {
  final error = await action;
  if (error != null && context.mounted) context.showMessage(error);
}

class FollowButton extends StatelessWidget {
  const FollowButton({super.key, required this.post, required this.viewModel});

  final FeedPost post;
  final FeedViewModel viewModel;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () =>
        reportFeedError(context, viewModel.toggleFollowing(post)),
    style: TextButton.styleFrom(
      foregroundColor: post.isFollowing
          ? context.colors.muted
          : context.colors.accent,
    ),
    child: Text(post.isFollowing ? 'Following' : 'Follow'),
  );
}

/// Like and save, with the counts.
class FeedActions extends StatelessWidget {
  const FeedActions({super.key, required this.post, required this.viewModel});

  final FeedPost post;
  final FeedViewModel viewModel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: post.isLiked ? 'Unlike' : 'Like',
        onPressed: () => reportFeedError(context, viewModel.toggleLiked(post)),
        icon: PopSwitcher(
          child: Icon(
            post.isLiked
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            key: ValueKey(post.isLiked),
            color: post.isLiked ? context.colors.accentPink : context.colors.ink,
          ),
        ),
      ),
      _count(
        context,
        post.likes,
        '${post.likes} ${post.likes == 1 ? 'like' : 'likes'}',
      ),
      const SizedBox(width: 18),
      Icon(
        Icons.chat_bubble_outline_rounded,
        size: 21,
        color: context.colors.ink,
      ),
      const SizedBox(width: 8),
      _count(
        context,
        post.comments,
        '${post.comments} ${post.comments == 1 ? 'comment' : 'comments'}',
      ),
      const Spacer(),
      IconButton(
        tooltip: post.isSaved ? 'Remove from saved' : 'Save',
        onPressed: () => reportFeedError(context, viewModel.toggleSaved(post)),
        icon: PopSwitcher(
          child: Icon(
            post.isSaved
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            key: ValueKey(post.isSaved),
            color: post.isSaved ? context.colors.accent : context.colors.ink,
          ),
        ),
      ),
    ],
  );

  Widget _count(BuildContext context, int value, String label) => Text(
    compactCount(value),
    semanticsLabel: label,
    style: context.text.labelLarge,
  );
}
