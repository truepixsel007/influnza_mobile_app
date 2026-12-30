import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_assets.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../models/app_notification.dart';
import '../../models/creator_listing.dart';
import '../../models/creator_profile.dart';
import '../../models/feed.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/creator_campaigns_view_model.dart';
import '../../viewmodels/creator_view_model.dart';
import '../../viewmodels/feed_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_nav_bar.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/main_screen_back.dart';
import '../../widgets/motion.dart';
import '../../widgets/status_widgets.dart';
import '../../widgets/tab_pager.dart';
import '../feed/feed_view.dart';
import '../orders/order_detail_screen.dart';
import '../verification/creator_setup_screen.dart';
import 'creator_bookings_view.dart';
import 'creator_campaign_screen.dart';
import 'creator_campaign_widgets.dart';
import 'creator_campaigns_view.dart';
import 'creator_dashboard_view.dart';
import 'creator_profile_view.dart';

/// In the order the bar shows them.
enum CreatorTab { home, campaigns, bookings, profile }

/// Shell of the Creator app: four tabs to tap or swipe between, under the
/// glass bar.
class CreatorHomeScreen extends StatefulWidget {
  const CreatorHomeScreen({super.key});

  @override
  State<CreatorHomeScreen> createState() => _CreatorHomeScreenState();
}

class _CreatorHomeScreenState extends State<CreatorHomeScreen> {
  late final _deps = AppScope.of(context);
  late final _viewModel = CreatorViewModel(_deps.creator, _deps.orders)..load();
  late final _campaigns = CreatorCampaignsViewModel(_deps.campaigns)..load();
  late final _feed = FeedViewModel(
    _deps.feed,
    forCreator: true,
    isSignedIn: () => _deps.session.isSignedIn,
  )..load();
  HomeSection _section = HomeSection.feed;
  CreatorTab _tab = CreatorTab.home;
  final _history = TabHistory(CreatorTab.home);
  final _pager = PageController();

  static const _items = [
    NavItem('Home', Icons.home_outlined, Icons.home_rounded),
    NavItem('Campaigns', Icons.campaign_outlined, Icons.campaign_rounded),
    NavItem(
      'Bookings',
      Icons.calendar_month_outlined,
      Icons.calendar_month_rounded,
    ),
    NavItem('Profile', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _deps.notifications.load();
    _deps.catalog.catalog().ignore();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _campaigns.dispose();
    _feed.dispose();
    _pager.dispose();
    super.dispose();
  }

  void _select(CreatorTab tab) {
    _history.moved(from: _tab, to: tab);
    _show(tab);
  }

  /// Back to the tab the user came from. False on Home.
  bool _back() {
    final previous = _history.before(_tab);
    if (previous == null) return false;
    _history.wentBack();
    _show(previous);
    return true;
  }

  void _show(CreatorTab tab) {
    FocusScope.of(context).unfocus();
    setState(() => _tab = tab);
    ApiLogger.screens.tab(tab == CreatorTab.home ? null : tab.name);
  }

  void _openBookings(BookingTab tab) {
    _viewModel.showBookingTab(tab);
    _select(CreatorTab.bookings);
  }

  void _openCampaigns(CampaignTab tab) {
    _campaigns.showTab(tab);
    _select(CreatorTab.campaigns);
  }

  void _openCampaign(String id) => context.push<void>(
    CreatorCampaignScreen(
      campaignId: id,
      viewModel: _campaigns,
      onOpenOrder: _openOrder,
    ),
  );

  void _openOrder(String id) => context.push<void>(
    OrderDetailScreen(
      orderId: id,
      initial: _viewModel.bookings.where((o) => o.id == id).firstOrNull,
      onChanged: _viewModel.replaceOrder,
    ),
  );

  void _openNotification(AppNotification notification) {
    if (notification.orderId case final id?) {
      _openOrder(id);
    } else if (notification.campaignId case final id?) {
      _openCampaign(id);
    }
  }

  /// Setup can change the profile, services and payout account, so reload
  /// once it closes.
  Future<void> _openSetup() async {
    await context.push<void>(const CreatorSetupScreen());
    if (!mounted) return;
    await _viewModel.refresh();
    await Future.wait([_campaigns.load(), _feed.load()]);
  }

  Future<void> _refreshAll() async {
    await Future.wait([_viewModel.refresh(), _deps.notifications.load()]);
  }

  Future<void> _refreshFeed() => Future.wait([
    _feed.load(),
    _campaigns.load(),
    _deps.notifications.load(),
  ]);

  Widget _sectionTabs() => HomeSectionTabs(
    selected: _section,
    onSelected: (section) => setState(() => _section = section),
  );

  Widget _feedView() => FeedView(
    viewModel: _feed,
    onRefresh: _refreshFeed,
    onFinishProfile: _openSetup,
    onOpenAccount: _feed.pickAccount,
    header: [
      HomeHeader(
        tagline: AppStrings.creatorTagline,
        avatar: CreatorAvatar.forId(_viewModel.profile.id),
        notifications: _deps.notifications,
        onOpenNotification: _openNotification,
        onAvatarTap: () => _select(CreatorTab.profile),
      ),
      const SizedBox(height: 12),
      _sectionTabs(),
      // These wait on the creator, so they show on both sides of the tab.
      if (!_viewModel.profile.isListed &&
          _viewModel.profile.status != ProfileStatus.approved) ...[
        const SizedBox(height: 12),
        CreatorSetupBanner(profile: _viewModel.profile, onTap: _openSetup),
      ],
      if (_viewModel.requests.firstOrNull case final request?) ...[
        const SizedBox(height: 12),
        BookingRequestBanner(
          request,
          onTap: () => _openBookings(BookingTab.requests),
        ),
      ],
    ],
    cardFor: (post) => switch (post) {
      CampaignPost(:final campaign, :final coverUrl) => FeedCampaignCard(
        campaign: campaign,
        viewModel: _campaigns,
        coverUrl: coverUrl,
        onOpen: (campaign) => _openCampaign(campaign.id),
        trailing: _feed.isSocial && post.ownerId != null
            ? FollowButton(post: post, viewModel: _feed)
            : null,
        footer: _feed.isSocial
            ? FeedActions(post: post, viewModel: _feed)
            : null,
      ),
      // Creators are only shown to brands.
      CreatorPost() => const SizedBox.shrink(),
    },
  );

  @override
  Widget build(BuildContext context) => MainScreenBack(
    onBack: _back,
    child: Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([_viewModel, _campaigns, _feed]),
          builder: (context, _) => ContentSwitcher(
            loading: _viewModel.status == LoadStatus.loading,
            skeleton: const CreatorDashboardSkeleton(),
            builder: (context) => _viewModel.status == LoadStatus.failed
                ? LoadFailedView(
                    message: _viewModel.error,
                    onRetry: _viewModel.load,
                  )
                : TabPager(
                    controller: _pager,
                    index: _tab.index,
                    onSwiped: (page) => _select(CreatorTab.values[page]),
                    children: [
                      if (_section == HomeSection.feed)
                        _feedView()
                      else
                        CreatorDashboardView(
                          sectionTabs: _sectionTabs(),
                          viewModel: _viewModel,
                          campaigns: _campaigns,
                          notifications: _deps.notifications,
                          onRefresh: _refreshAll,
                          onOpenBookings: _openBookings,
                          onOpenCampaigns: _openCampaigns,
                          onOpenCampaign: _openCampaign,
                          onOpenNotification: _openNotification,
                          onOpenProfile: () => _select(CreatorTab.profile),
                          onSetup: _openSetup,
                        ),
                      CreatorCampaignsView(
                        viewModel: _campaigns,
                        onOpen: _openCampaign,
                        onFinishProfile: _openSetup,
                      ),
                      CreatorBookingsView(viewModel: _viewModel),
                      CreatorProfileView(
                        viewModel: _viewModel,
                        onSetup: _openSetup,
                        onOpenApplications: () =>
                            _openCampaigns(CampaignTab.applied),
                        onOpenHistory: () => _openBookings(BookingTab.history),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      bottomNavigationBar: AppNavBar(
        items: _items,
        selectedIndex: _tab.index,
        onSelected: (index) => _select(CreatorTab.values[index]),
        pager: _pager,
      ),
    ),
  );
}
