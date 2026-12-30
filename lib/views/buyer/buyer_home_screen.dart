import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_assets.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../models/app_notification.dart';
import '../../models/campaign.dart';
import '../../models/catalog.dart';
import '../../models/creator_listing.dart';
import '../../models/feed.dart';
import '../../models/order.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/buyer_campaigns_view_model.dart';
import '../../viewmodels/buyer_view_model.dart';
import '../../viewmodels/feed_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_nav_bar.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/main_screen_back.dart';
import '../../widgets/motion.dart';
import '../../widgets/status_widgets.dart';
import '../../widgets/success_sheet.dart';
import '../../widgets/tab_pager.dart';
import '../auth/sign_in_sheet.dart';
import '../feed/creator_post_card.dart';
import '../feed/feed_view.dart';
import '../orders/order_detail_screen.dart';
import 'buyer_campaign_screen.dart';
import 'buyer_campaigns_view.dart';
import 'buyer_cart_view.dart';
import 'buyer_dashboard_view.dart';
import 'buyer_profile_view.dart';
import 'buyer_search_view.dart';
import 'creator_detail_screen.dart';
import 'post_requirement_screen.dart';

enum BuyerTab { home, search, cart, campaigns, profile }

/// Shell of the Brand app: four tabs to tap or swipe between, under the glass
/// bar.
class BuyerHomeScreen extends StatefulWidget {
  const BuyerHomeScreen({super.key});

  @override
  State<BuyerHomeScreen> createState() => _BuyerHomeScreenState();
}

class _BuyerHomeScreenState extends State<BuyerHomeScreen> {
  late final _deps = AppScope.of(context);
  late final _viewModel = BuyerViewModel(
    _deps.buyer,
    _deps.catalog,
    _deps.orders,
    isSignedIn: () => _deps.session.isSignedIn,
    userId: _deps.session.user?.id,
  )..load();
  late final _campaigns = BuyerCampaignsViewModel(
    _deps.campaigns,
    _deps.payments,
  );
  late final _feed = FeedViewModel(
    _deps.feed,
    forCreator: false,
    isSignedIn: () => _signedIn,
  )..load();
  HomeSection _homeSection = HomeSection.feed;
  BuyerTab _tab = BuyerTab.home;
  final _history = TabHistory(BuyerTab.home);
  final _pager = PageController();
  CampaignSection _section = CampaignSection.requirements;

  // Search has no tab: the search box at the top of Home opens it.
  static const _barTabs = [
    BuyerTab.home,
    BuyerTab.campaigns,
    BuyerTab.cart,
    BuyerTab.profile,
  ];

  static List<NavItem> _items(int cartCount) => [
    const NavItem('Home', Icons.home_outlined, Icons.home_rounded),
    const NavItem('Campaigns', Icons.campaign_outlined, Icons.campaign_rounded),
    NavItem(
      'Cart',
      Icons.shopping_cart_outlined,
      Icons.shopping_cart_rounded,
      badge: cartCount,
    ),
    const NavItem(
      'Profile',
      Icons.person_outline_rounded,
      Icons.person_rounded,
    ),
  ];

  bool get _signedIn => _deps.session.isSignedIn;

  @override
  void initState() {
    super.initState();
    // Guests have no campaigns, cart or notifications. Signing in opens this
    // screen afresh.
    if (_signedIn) {
      _campaigns.load();
      _deps.cart.load();
      _deps.notifications.load();
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _campaigns.dispose();
    _feed.dispose();
    _pager.dispose();
    super.dispose();
  }

  void _select(BuyerTab tab) {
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

  void _show(BuyerTab tab) {
    FocusScope.of(context).unfocus();
    setState(() => _tab = tab);
    ApiLogger.screens.tab(tab == BuyerTab.home ? null : tab.name);
  }

  void _searchNiche(Niche? niche) {
    _viewModel.updateFilter(CreatorFilter(niche: niche));
    _select(BuyerTab.search);
  }

  Future<void> _openCreator(CreatorListing creator) async {
    final openCart = await context.push<bool>(
      CreatorDetailScreen(creator: creator, viewModel: _viewModel),
    );
    if (openCart != true || !mounted) return;
    // The profile may have been opened from a campaign.
    final shell = ModalRoute.of(context);
    Navigator.popUntil(context, (route) => route == shell);
    _select(BuyerTab.cart);
  }

  void _openSection(CampaignSection section) {
    setState(() => _section = section);
    _select(BuyerTab.campaigns);
  }

  void _openCampaign(Campaign campaign) => _openCampaignId(campaign.id);

  void _openCampaignId(String id) => context.push<void>(
    BuyerCampaignScreen(
      campaignId: id,
      viewModel: _campaigns,
      onOpenCreator: _openCreator,
      onEdit: _edit,
      onOpenOrder: _openOrderId,
    ),
  );

  void _openOrder(Order order) => _openOrderId(order.id, initial: order);

  Future<void> _openOrderId(String id, {Order? initial}) async {
    await context.push<void>(
      OrderDetailScreen(
        orderId: id,
        initial:
            initial ?? _viewModel.orders.where((o) => o.id == id).firstOrNull,
        onChanged: _viewModel.replaceOrder,
      ),
    );
    // A hire or payment may have added orders that the list hasn't seen.
    if (mounted && !_viewModel.orders.any((o) => o.id == id)) {
      await _viewModel.loadOrders();
    }
  }

  void _openNotification(AppNotification notification) {
    if (notification.orderId case final id?) {
      _openOrderId(id);
    } else if (notification.campaignId case final id?) {
      _openCampaignId(id);
    }
  }

  Future<Catalog?> _catalog() async {
    try {
      return await _deps.catalog.catalog();
    } on Object catch (e) {
      if (mounted) context.showMessage(messageOf(e));
      return null;
    }
  }

  Future<void> _edit(Campaign campaign) async {
    final catalog = await _catalog();
    if (catalog == null || !mounted) return;
    final saved = await context.pushModal<Campaign>(
      PostRequirementScreen(
        catalog: catalog,
        cities: _viewModel.cities,
        editing: campaign,
        onPublish: (brief) => _campaigns.update(campaign.id, brief),
      ),
    );
    if (saved != null && mounted) {
      context.showMessage('Saved. Our team will review it again.');
    }
  }

  Future<void> _postRequirement(ServiceCategory? category) async {
    if (!_signedIn) {
      return showBuyerSignInSheet(
        context,
        title: 'Sign in to post',
        message: 'You need an account so creators can apply to you.',
      );
    }
    final catalog = await _catalog();
    if (catalog == null || !mounted) return;
    final campaign = await context.pushModal<Campaign>(
      PostRequirementScreen(
        catalog: catalog,
        cities: _viewModel.cities,
        category: category,
        onPublish: _campaigns.post,
      ),
    );
    if (campaign == null || !mounted) return;
    _openSection(CampaignSection.requirements);
    await showSuccessSheet(
      context,
      title: 'Campaign sent for review',
      message:
          'Our team checks “${campaign.title}” before creators see it. '
          'You’ll review every application here.',
      actionLabel: 'View my campaigns',
    );
  }

  Future<void> _refreshHome() => Future.wait([
    _viewModel.load(),
    if (_signedIn) ...[_campaigns.load(), _deps.notifications.load()],
  ]);

  Future<void> _refreshCampaigns() =>
      Future.wait([_campaigns.load(), _viewModel.loadOrders()]);

  void _ordersPlaced() {
    _viewModel.loadOrders();
    _openSection(CampaignSection.orders);
  }

  void _signIn() => showBuyerSignInSheet(
    context,
    title: 'Sign in to book',
    message: 'You need an account to book creators and pay.',
  );

  Future<void> _refreshFeed() =>
      Future.wait([_feed.load(), if (_signedIn) _deps.notifications.load()]);

  Widget _sectionTabs() => HomeSectionTabs(
    selected: _homeSection,
    onSelected: (section) => setState(() => _homeSection = section),
  );

  Widget _feedView() => FeedView(
    viewModel: _feed,
    onRefresh: _refreshFeed,
    onOpenAccount: (account) {
      if (account.creator case final creator?) _openCreator(creator);
    },
    header: [
      HomeHeader(
        tagline: AppStrings.buyerTagline,
        avatar: switch (_deps.session.user) {
          final user? => CreatorAvatar.forId(user.id),
          null => CreatorAvatar.curls,
        },
        notifications: _signedIn ? _deps.notifications : null,
        onOpenNotification: _openNotification,
        onAvatarTap: () => _select(BuyerTab.profile),
      ),
      const SizedBox(height: 12),
      _sectionTabs(),
      const SizedBox(height: 12),
      CreatorSearchBox(onTap: () => _searchNiche(null)),
    ],
    cardFor: (post) => switch (post) {
      CreatorPost(:final creator) => CreatorPostCard(
        post: post,
        viewModel: _feed,
        isFavourite: _viewModel.isSaved(creator.id),
        onToggleFavourite: () => _viewModel.toggleSaved(creator.id),
        onOpen: () => _openCreator(creator),
      ),
      // Campaigns are only shown to creators.
      CampaignPost() => const SizedBox.shrink(),
    },
  );

  @override
  Widget build(BuildContext context) {
    // Search is reached from Home and shares its page, so Home stays lit
    // while it is open.
    final barIndex = _barTabs.indexOf(
      _tab == BuyerTab.search ? BuyerTab.home : _tab,
    );
    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        _campaigns,
        _feed,
        _deps.cart,
        _deps.session,
      ]),
      builder: (context, _) => MainScreenBack(
        onBack: _back,
        child: Scaffold(
          extendBody: true,
          resizeToAvoidBottomInset: false,
          body: AppBackground(
            child: ContentSwitcher(
              loading: _viewModel.status == LoadStatus.loading,
              skeleton: const BuyerDashboardSkeleton(),
              builder: (context) => _viewModel.status == LoadStatus.failed
                  ? LoadFailedView(
                      message: _viewModel.error,
                      onRetry: _viewModel.load,
                    )
                  : TabPager(
                      controller: _pager,
                      index: barIndex,
                      onSwiped: (page) => _select(_barTabs[page]),
                      children: [
                        FadeIndexedStack(
                          index: _tab == BuyerTab.search ? 1 : 0,
                          // Built in here, not once above: the same widget
                          // object again would be skipped, and changes to the
                          // filter or the saved creators would not show.
                          children: [
                            if (_homeSection == HomeSection.feed)
                              _feedView()
                            else
                              BuyerDashboardView(
                                sectionTabs: _sectionTabs(),
                                viewModel: _viewModel,
                                campaigns: _campaigns,
                                onPost: _postRequirement,
                                onOpenCampaign: _openCampaign,
                                onOpenSection: _openSection,
                                onOpenOrder: _openOrder,
                                onOpenNotification: _openNotification,
                                onRefresh: _refreshHome,
                                onSearch: _searchNiche,
                                onOpenCreator: _openCreator,
                                onOpenProfile: () => _select(BuyerTab.profile),
                              ),
                            BuyerSearchView(
                              viewModel: _viewModel,
                              onOpenCreator: _openCreator,
                            ),
                          ],
                        ),
                        BuyerCampaignsView(
                          section: _section,
                          onSection: (section) =>
                              setState(() => _section = section),
                          signedIn: _signedIn,
                          campaigns: _campaigns,
                          categories: _viewModel.categories,
                          onPost: _postRequirement,
                          onOpenCampaign: _openCampaign,
                          onOpenOrder: _openOrder,
                          orders: _signedIn ? _viewModel.orders : const [],
                          ordersLoading: _viewModel.ordersLoading,
                          ordersError: _viewModel.ordersError,
                          onRefresh: _refreshCampaigns,
                          onRetryOrders: _viewModel.loadOrders,
                          onBrowse: () => _searchNiche(null),
                        ),
                        BuyerCartView(
                          cart: _deps.cart,
                          signedIn: _signedIn,
                          onBrowse: () => _searchNiche(null),
                          onSignIn: _signIn,
                          onOrdersPlaced: _ordersPlaced,
                        ),
                        BuyerProfileView(onOpenCampaigns: _openSection),
                      ],
                    ),
            ),
          ),
          bottomNavigationBar: AppNavBar(
            items: _items(_deps.cart.items.length),
            selectedIndex: barIndex < 0 ? null : barIndex,
            onSelected: (index) => _select(_barTabs[index]),
            pager: _pager,
          ),
        ),
      ),
    );
  }
}
