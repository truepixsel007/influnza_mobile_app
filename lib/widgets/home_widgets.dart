import 'package:flutter/material.dart';

import '../core/network/api_logger.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_notification.dart';
import '../models/creator_listing.dart';
import 'app_art.dart';
import 'app_background.dart';
import 'brand.dart';
import 'empty_state.dart';
import 'glossy_icon.dart';
import '../viewmodels/base_view_model.dart';
import '../viewmodels/notifications_view_model.dart';
import 'soft_card.dart';
import 'status_widgets.dart';
import 'theme_switch.dart';
import 'glass_sheet.dart';
import 'liquid_glass.dart';
import 'motion.dart';
import 'skeleton.dart';

/// Logo, notification bell, light or dark switch and avatar, shown at the top of both homes.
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
              style: headerIconStyle,
              onPressed: () => showNotificationsSheet(
                context,
                bell,
                onOpen: onOpenNotification,
              ),
              icon: Badge(
                // Three digits would reach the switch beside the bell.
                label: Text(bell.unread > 9 ? '9+' : '${bell.unread}'),
                isLabelVisible: bell.unread > 0,
                backgroundColor: AppColors.pinkDeep,
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: context.colors.ink,
                  size: 27,
                ),
              ),
            ),
          ),
        const ThemeSwitch(),
        const SizedBox(width: 6),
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
  return showGlassSheet<void>(
    context,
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
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'Notifications',
                      style: sheetContext.text.titleLarge,
                    ),
                  ),
                ),
                if (notifications.unread > 0)
                  TextButton(
                    onPressed: notifications.markAllRead,
                    child: const Text('Mark all read'),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (notifications.status == LoadStatus.loading &&
                notifications.items.isEmpty)
              Skeleton(
                child: Column(
                  children: [
                    for (var i = 0; i < 3; i++)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: SoftCard(child: BoneRow(icon: 42, trailing: 0)),
                      ),
                  ],
                ),
              )
            else if (notifications.status == LoadStatus.failed)
              LoadFailedView(
                title: 'Couldn’t load notifications',
                message: notifications.error,
                onRetry: notifications.load,
              )
            else if (notifications.items.isEmpty)
              const Center(
                child: EmptyState(
                  scene: EmptyScene.notifications,
                  title: 'You’re all caught up',
                  message:
                      'News about your bookings, campaigns and payments '
                      'shows up here.',
                ),
              ),
            for (final item in notifications.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SoftCard(
                  color: item.read ? null : context.colors.surfaceTint,
                  onTap: () {
                    notifications.markRead(item);
                    if (onOpen != null &&
                        (item.orderId != null || item.campaignId != null)) {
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
                            Text(
                              item.title,
                              style: sheetContext.text.titleMedium,
                            ),
                            if (item.body.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                item.body,
                                style: sheetContext.text.bodyMedium.muted(
                                  sheetContext,
                                ),
                              ),
                            ],
                            if (item.createdAt case final at?) ...[
                              const SizedBox(height: 4),
                              Text(
                                timeAgo(at),
                                style: sheetContext.text.bodySmall.muted(
                                  sheetContext,
                                ),
                              ),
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
    color: Color.lerp(tone.soft(context.colors), context.colors.surface, 0.35)!,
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
          // One word a line, shrunk if needed, so no word is cut in two.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label.contains('\n')
                  ? label
                  : label.replaceAll(RegExp(r' (?!&)'), '\n'),
              semanticsLabel: label,
              textAlign: TextAlign.center,
              style: context.text.labelMedium?.copyWith(
                color: context.colors.ink,
                fontSize: 11.5,
                height: 1.25,
              ),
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GlossyIcon(item.icon, tone: item.tone, size: 24),
                            const SizedBox(width: 7),
                            Text(item.value, style: context.text.titleLarge),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          item.label,
                          style: context.text.bodySmall.muted(context),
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
  const MenuCard(this.items, {super.key, this.header});

  final List<MenuItem> items;

  /// A row of another kind above the items, such as a switch.
  final Widget? header;

  @override
  Widget build(BuildContext context) => SoftCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        ?header,
        for (final (i, item) in items.indexed) ...[
          if (i > 0 || header != null) const Divider(height: 1, indent: 60),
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
                              style: context.text.bodySmall.muted(context),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.colors.muted,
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
/// profiles. With [onEdit], a pencil sits in the top-right corner.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.avatar,
    required this.name,
    required this.detail,
    required this.extra,
    this.onEdit,
    this.verified = false,
    this.live = false,
  });

  final CreatorAvatar avatar;
  final String name;
  final String detail;
  final Widget extra;
  final VoidCallback? onEdit;

  /// Puts a check mark after the name.
  final bool verified;

  /// Puts a green dot on the avatar: brands can find this profile.
  final bool live;

  static const _padding = EdgeInsets.all(14);

  @override
  Widget build(BuildContext context) {
    final onEdit = this.onEdit;
    if (onEdit == null) {
      return SoftCard(padding: _padding, child: _content(context));
    }
    return SoftCard(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Padding(padding: _padding, child: _content(context)),
          // The touch area reaches past the circle, close to the card's edge.
          Positioned(top: 2, right: 2, child: _EditButton(onEdit)),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    // On narrow phones and with large text, the extras get the full width.
    final narrow =
        MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(300);
    if (!narrow) return _top(context, 70, extra);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_top(context, 56, null), const SizedBox(height: 10), extra],
    );
  }

  Widget _top(BuildContext context, double avatarSize, Widget? extra) => Row(
    children: [
      _avatar(context, avatarSize),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              // Keeps a long name clear of the pencil.
              padding: EdgeInsets.only(right: onEdit == null ? 0 : 34),
              child: Text.rich(
                TextSpan(
                  text: name,
                  children: [
                    // In the text, so it follows the last word of a long name.
                    if (verified)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: Icon(
                            Icons.verified_rounded,
                            size: 18,
                            color: context.colors.success,
                            semanticLabel: 'Approved',
                          ),
                        ),
                      ),
                  ],
                ),
                style: context.text.titleLarge,
              ),
            ),
            const SizedBox(height: 2),
            Text(detail, style: context.text.bodySmall.muted(context)),
            if (extra != null) ...[const SizedBox(height: 8), extra],
          ],
        ),
      ),
    ],
  );

  Widget _avatar(BuildContext context, double size) => !live
      ? CharacterAvatar(avatar, size: size)
      : Stack(
          children: [
            CharacterAvatar(avatar, size: size),
            Positioned(
              right: 2,
              bottom: 2,
              child: Semantics(
                label: 'Visible to brands',
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF10B981),
                    border: Border.all(color: context.colors.frame, width: 2),
                  ),
                ),
              ),
            ),
          ],
        );
}

/// The pencil on a [ProfileCard].
class _EditButton extends StatelessWidget {
  const _EditButton(this.onPressed);

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Edit profile',
    onPressed: onPressed,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    icon: Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.lavender,
      ),
      child: Icon(Icons.edit_rounded, size: 17, color: context.colors.accent),
    ),
  );
}

/// Scrolling page inside a tab. Bottom padding clears the floating bar, whose
/// height the scaffold reports as bottom padding when `extendBody` is set.
class TabPage extends StatefulWidget {
  const TabPage({
    super.key,
    this.title,
    this.action,
    required this.children,
    this.onRefresh,
    this.onNearEnd,
  });

  final String? title;

  /// An icon button at the end of the [title] line.
  final Widget? action;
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
      onRefresh: ApiLogger.screens.onRefresh(onRefresh),
      edgeOffset: MediaQuery.paddingOf(context).top,
      color: context.colors.accent,
      child: list,
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        ResponsiveBody(
          child: _refreshable(
            EntranceList(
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
                    // The button's touch area makes up the difference.
                    padding: widget.action == null
                        ? const EdgeInsets.only(top: 6, bottom: 12)
                        : const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              widget.title!,
                              style: context.text.headlineSmall,
                            ),
                          ),
                        ),
                        ?widget.action,
                      ],
                    ),
                  ),
                ...widget.children,
              ],
            ),
          ),
        ),
        // Keeps the clock readable while content scrolls under it.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: padding.top,
          child: IgnorePointer(child: _StatusBarGlass(visible: _scrolled)),
        ),
      ],
    );
  }
}

/// Frosted strip behind the clock and battery. Its blur grows in, as a blur
/// cannot be faded with opacity.
class _StatusBarGlass extends StatelessWidget {
  const _StatusBarGlass({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    duration: const Duration(milliseconds: 180),
    tween: Tween<double>(end: visible ? 1 : 0),
    builder: (context, shown, child) {
      if (shown == 0) return const SizedBox.shrink();
      final tint = context.colors.pageGradient.colors.first;
      return ClipRect(
        child: BackdropFilter(
          filter: glassBlur(14 * shown),
          child: ColoredBox(color: tint.withValues(alpha: 0.62 * shown)),
        ),
      );
    },
  );
}

/// A home tab that is still loading: the logo, bell and avatar at the top,
/// then [children].
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ResponsiveBody(
    child: SkeletonPage(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 4,
        16,
        0,
      ),
      children: [
        const Row(
          children: [
            Bone(width: 42, height: 42, radius: 14),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Bone(share: 0.62, height: 15),
                  SizedBox(height: 7),
                  Bone(share: 0.8, height: 9),
                ],
              ),
            ),
            Bone.circle(28),
            SizedBox(width: 14),
            Bone.circle(42),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}

/// Placeholder for a `HeroCarousel`, with its page dots.
class HeroBone extends StatelessWidget {
  const HeroBone({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      Bone(height: 158, radius: AppRadii.hero),
      SizedBox(height: 8),
      Bone(width: 44, height: 7),
    ],
  );
}

/// Placeholder for a row of [ActionTile]s.
class ActionTileBones extends StatelessWidget {
  const ActionTileBones({super.key, required this.count, required this.gap});

  final int count;
  final double gap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < count; i++) ...[
        if (i > 0) SizedBox(width: gap),
        const Expanded(
          child: SoftCard(
            radius: 22,
            padding: EdgeInsets.fromLTRB(8, 10, 8, 12),
            child: Column(
              children: [
                Bone(width: 38, height: 38, radius: 13),
                SizedBox(height: 10),
                Bone(height: 9),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}
