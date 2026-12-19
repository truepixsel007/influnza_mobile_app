import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_notification.dart';
import '../models/creator_listing.dart';
import 'app_art.dart';
import 'app_background.dart';
import 'brand.dart';
import 'glossy_icon.dart';
import '../viewmodels/base_view_model.dart';
import '../viewmodels/notifications_view_model.dart';
import 'soft_card.dart';
import 'status_widgets.dart';

/// Logo, notification bell and avatar, shown at the top of both homes.
/// Guests have no [notifications], so the bell is hidden.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.tagline,
    required this.avatar,
    required this.notifications,
    required this.onAvatarTap,
    this.onOpenNotification,
  });

  final String tagline;
  final CreatorAvatar avatar;
  final NotificationsViewModel? notifications;
  final VoidCallback onAvatarTap;

  /// Opens what a notification is about, such as its order.
  final ValueChanged<AppNotification>? onOpenNotification;

  @override
  Widget build(BuildContext context) {
    final bell = notifications;
    return Row(
      children: [
        Expanded(child: BrandLockup(tagline: tagline)),
        if (bell != null)
          ListenableBuilder(
            listenable: bell,
            builder: (context, _) => IconButton(
              tooltip: 'Notifications, ${bell.unread} new',
              onPressed: () => showNotificationsSheet(
                context,
                bell,
                onOpen: onOpenNotification,
              ),
              icon: Badge.count(
                count: bell.unread,
                isLabelVisible: bell.unread > 0,
                backgroundColor: AppColors.pinkDeep,
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.ink,
                  size: 27,
                ),
              ),
            ),
          ),
        const SizedBox(width: 4),
        Semantics(
          container: true,
          button: true,
          label: 'Open profile',
          child: GestureDetector(
            onTap: onAvatarTap,
            child: CharacterAvatar(avatar, size: 42),
          ),
        ),
      ],
    );
  }
}

/// Loads the latest notifications and marks each one read when opened.
Future<void> showNotificationsSheet(
  BuildContext context,
  NotificationsViewModel notifications, {
  ValueChanged<AppNotification>? onOpen,
}) {
  notifications.load();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: notifications,
      builder: (sheetContext, _) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Notifications', style: sheetContext.text.titleLarge),
                ),
                if (notifications.unread > 0)
                  TextButton(
                    onPressed: notifications.markAllRead,
                    child: const Text('Mark all read'),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (notifications.status == LoadStatus.loading && notifications.items.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: LoadingView())
            else if (notifications.status == LoadStatus.failed)
              LoadFailedView(
                title: 'Couldn’t load notifications',
                message: notifications.error,
                onRetry: notifications.load,
              )
            else if (notifications.items.isEmpty)
              Text('You’re all caught up.', style: sheetContext.text.bodyMedium.muted),
            for (final item in notifications.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SoftCard(
                  color: item.read ? Colors.white : const Color(0xFFFBF7FF),
                  onTap: () {
                    notifications.markRead(item);
                    if (onOpen != null && (item.orderId != null || item.campaignId != null)) {
                      Navigator.pop(sheetContext);
                      onOpen(item);
                    }
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlossyIcon(
                        item.read
                            ? Icons.notifications_none_rounded
                            : Icons.notifications_active_rounded,
                        tone: item.read ? IconTone.blue : IconTone.purple,
                        size: 42,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title, style: sheetContext.text.titleMedium),
                            if (item.body.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(item.body, style: sheetContext.text.bodyMedium.muted),
                            ],
                            if (item.createdAt case final at?) ...[
                              const SizedBox(height: 4),
                              Text(timeAgo(at), style: sheetContext.text.bodySmall.muted),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Tinted tile with a glossy icon over a short label.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.tone,
    required this.onTap,
    this.badge = 0,
  });

  final String label;
  final IconData icon;
  final IconTone tone;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) => SoftCard(
    onTap: onTap,
    radius: 22,
    color: Color.lerp(tone.soft, Colors.white, 0.35)!,
    padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
    child: Align(
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Badge.count(
            count: badge,
            isLabelVisible: badge > 0,
            backgroundColor: AppColors.pinkDeep,
            child: GlossyIcon(icon, tone: tone, size: 38),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            style: context.text.labelMedium?.copyWith(
              color: AppColors.ink,
              fontSize: 11.5,
              height: 1.25,
            ),
          ),
        ],
      ),
    ),
  );
}

class StatItem {
  const StatItem(this.value, this.label, this.icon, this.tone);

  final String value;
  final String label;
  final IconData icon;
  final IconTone tone;
}

/// One slim card holding a row of headline numbers.
class StatsCard extends StatelessWidget {
  const StatsCard(this.items, {super.key});

  final List<StatItem> items;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
    child: IntrinsicHeight(
      child: Row(
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const VerticalDivider(width: 1, indent: 4, endIndent: 4),
            Expanded(
              child: MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GlossyIcon(item.icon, tone: item.tone, size: 24),
                            const SizedBox(width: 7),
                            Text(item.value, style: context.text.titleLarge),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(item.label, style: context.text.bodySmall.muted),
                      ],
                    ),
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

class MenuItem {
  const MenuItem(this.icon, this.tone, this.title, this.onTap, {this.detail});

  final IconData icon;
  final IconTone tone;
  final String title;
  final VoidCallback onTap;
  final String? detail;
}

/// Settings-style rows grouped in one card.
class MenuCard extends StatelessWidget {
  const MenuCard(this.items, {super.key});

  final List<MenuItem> items;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) const Divider(height: 1, indent: 60),
          Semantics(
            button: true,
            child: InkWell(
              onTap: item.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Row(
                  children: [
                    GlossyIcon(item.icon, tone: item.tone, size: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: context.text.titleMedium),
                          if (item.detail != null)
                            Text(
                              item.detail!,
                              style: context.text.bodySmall.muted,
                            ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Avatar beside a name, a line of detail and any [extra], at the top of both
/// profiles.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.avatar,
    required this.name,
    required this.detail,
    required this.extra,
  });

  final CreatorAvatar avatar;
  final String name;
  final String detail;
  final Widget extra;

  @override
  Widget build(BuildContext context) => SoftCard(
    child: Row(
      children: [
        CharacterAvatar(avatar, size: 72),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: context.text.titleLarge),
              const SizedBox(height: 2),
              Text(detail, style: context.text.bodySmall.muted),
              const SizedBox(height: 8),
              extra,
            ],
          ),
        ),
      ],
    ),
  );
}

/// Scrolling page inside a tab. Bottom padding clears the floating bar, whose
/// height the scaffold reports as bottom padding when `extendBody` is set.
class TabPage extends StatefulWidget {
  const TabPage({
    super.key,
    this.title,
    required this.children,
    this.onRefresh,
    this.onNearEnd,
  });

  final String? title;
  final List<Widget> children;

  /// Pull to refresh, when given.
  final Future<void> Function()? onRefresh;

  /// Called when the list is scrolled close to its end, to load another page.
  final VoidCallback? onNearEnd;

  @override
  State<TabPage> createState() => _TabPageState();
}

class _TabPageState extends State<TabPage> {
  final _controller = ScrollController();
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final scrolled = _controller.offset > 8;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
      final position = _controller.position;
      if (widget.onNearEnd != null &&
          position.maxScrollExtent > 0 &&
          position.extentAfter < 400) {
        widget.onNearEnd!();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _refreshable(Widget list) {
    final onRefresh = widget.onRefresh;
    if (onRefresh == null) return list;
    return RefreshIndicator(
      onRefresh: onRefresh,
      edgeOffset: MediaQuery.paddingOf(context).top,
      color: AppColors.primaryDeep,
      child: list,
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        ResponsiveBody(
          child: _refreshable(ListView(
            controller: _controller,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              padding.top + 4,
              16,
              padding.bottom + 14,
            ),
            children: [
              if (widget.title != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 12),
                  child: Semantics(
                    header: true,
                    child: Text(
                      widget.title!,
                      style: context.text.headlineSmall,
                    ),
                  ),
                ),
              ...widget.children,
            ],
          )),
        ),
        // Keeps the clock readable while content scrolls under it.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: padding.top + 12,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: _scrolled ? 1 : 0,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.7, 1],
                    colors: [Color(0xF0F3EAFF), Color(0x00F3EAFF)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
