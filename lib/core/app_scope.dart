import 'package:flutter/widgets.dart';

import '../services/auth_service.dart';
import '../services/buyer_service.dart';
import '../services/campaign_service.dart';
import '../services/catalog_service.dart';
import '../services/creator_service.dart';
import '../services/feed_service.dart';
import '../services/notification_service.dart';
import '../services/order_service.dart';
import '../services/payment_gateway.dart';
import '../services/payment_service.dart';
import '../viewmodels/cart_view_model.dart';
import '../viewmodels/creator_setup_view_model.dart';
import '../viewmodels/notifications_view_model.dart';
import '../viewmodels/session_view_model.dart';
import '../viewmodels/theme_view_model.dart';
import 'network/api_client.dart';

/// Services and app-wide view models, all over one [ApiClient].
class AppDependencies {
  AppDependencies({ApiClient? api, PaymentGateway? paymentGateway})
    : api = api ?? ApiClient() {
    auth = AuthService(this.api);
    catalog = CatalogService(this.api);
    creator = CreatorService(this.api);
    buyer = BuyerService(this.api);
    campaigns = CampaignService(this.api);
    orders = OrderService(this.api);
    feed = FeedService(this.api);
    notificationService = NotificationService(this.api);
    payments = PaymentService(
      this.api,
      paymentGateway ?? RazorpayGateway(),
      payer: () => {
        if (session.user case final user?) ...{
          if (user.name.isNotEmpty) 'name': user.name,
          'contact': ?user.phone,
          'email': ?user.email,
        },
      },
    );
    cart = CartViewModel(buyer, payments);
    notifications = NotificationsViewModel(notificationService);
    this.api.onSessionExpired = _expire;
  }

  final ApiClient api;
  late final AuthService auth;
  late final CatalogService catalog;
  late final CreatorService creator;
  late final BuyerService buyer;
  late final CampaignService campaigns;
  late final OrderService orders;
  late final FeedService feed;
  late final NotificationService notificationService;
  late final PaymentService payments;

  final session = SessionViewModel();

  /// Light or dark mode. Kept when the user signs out: it belongs to the
  /// phone, not the account.
  final theme = ThemeViewModel();
  late final CartViewModel cart;
  late final NotificationsViewModel notifications;

  CreatorSetupViewModel? _creatorSetup;

  /// Kept for the whole session, so steps finished before choosing "Do this
  /// later" show as done on return.
  CreatorSetupViewModel creatorSetup() =>
      _creatorSetup ??= CreatorSetupViewModel(creator, catalog);

  void _resetSessionState() {
    _creatorSetup?.dispose();
    _creatorSetup = null;
    cart.clear();
    notifications.clear();
  }

  /// Ends the session on the API and on this device.
  Future<void> signOut() async {
    _resetSessionState();
    session.signOut();
    await auth.signOut();
  }

  void _expire() {
    _resetSessionState();
    session.expire();
  }

  void dispose() {
    _creatorSetup?.dispose();
    session.dispose();
    theme.dispose();
    cart.dispose();
    notifications.dispose();
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.dependencies, required super.child});

  final AppDependencies dependencies;

  /// Does not register a rebuild, so it is safe to call from initState.
  static AppDependencies of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget.');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
