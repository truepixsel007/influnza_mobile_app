import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/models/campaign.dart';
import 'package:influnza_app/models/catalog.dart';
import 'package:influnza_app/models/creator_listing.dart';
import 'package:influnza_app/models/creator_profile.dart';
import 'package:influnza_app/models/order.dart';
import 'package:influnza_app/models/user_role.dart';
import 'package:influnza_app/services/auth_service.dart';
import 'package:influnza_app/viewmodels/buyer_campaigns_view_model.dart';
import 'package:influnza_app/viewmodels/buyer_view_model.dart';
import 'package:influnza_app/viewmodels/creator_campaigns_view_model.dart';
import 'package:influnza_app/viewmodels/creator_view_model.dart';
import 'package:influnza_app/viewmodels/login_view_model.dart';
import 'package:influnza_app/views/about/about_screen.dart';
import 'package:influnza_app/views/auth/otp_verification_screen.dart';
import 'package:influnza_app/views/auth/phone_login_screen.dart';
import 'package:influnza_app/views/auth/sign_in_sheet.dart';
import 'package:influnza_app/views/auth/sign_out.dart';
import 'package:influnza_app/views/auth/sign_up_screen.dart';
import 'package:influnza_app/views/buyer/buyer_campaign_screen.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/views/buyer/creator_detail_screen.dart';
import 'package:influnza_app/views/buyer/filter_sheet.dart';
import 'package:influnza_app/views/buyer/post_requirement_screen.dart';
import 'package:influnza_app/views/creator/apply_sheet.dart';
import 'package:influnza_app/views/creator/creator_campaign_screen.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';
import 'package:influnza_app/views/creator/creator_settings_screen.dart';
import 'package:influnza_app/views/creator/creator_sheets.dart';
import 'package:influnza_app/views/creator/profile_sheet.dart';
import 'package:influnza_app/views/earnings/earnings_screen.dart';
import 'package:influnza_app/views/onboarding/onboarding_screen.dart';
import 'package:influnza_app/views/orders/order_detail_screen.dart';
import 'package:influnza_app/views/splash/splash_screen.dart';
import 'package:influnza_app/views/support/contact_sheet.dart';
import 'package:influnza_app/views/verification/creator_setup_screen.dart';
import 'package:influnza_app/widgets/app_nav_bar.dart';
import 'package:influnza_app/widgets/confirm_dialog.dart';
import 'package:influnza_app/widgets/home_widgets.dart';
import 'package:influnza_app/widgets/success_sheet.dart';

import 'fake_backend.dart';

/// A screen size to check, with the notch and home indicator it comes with.
class Device {
  const Device(
    this.name,
    this.size,
    this.platform, {
    this.insets = EdgeInsets.zero,
    this.textScale = 1,
    this.keyboard = 0,
  });

  final String name;
  final Size size;
  final TargetPlatform platform;
  final EdgeInsets insets;
  final double textScale;
  final double keyboard;

  /// Sets the test window to this device until the test ends.
  void apply(WidgetTester tester, {double pixelRatio = 1}) {
    FakeViewPadding pad(EdgeInsets e) => FakeViewPadding(
      left: e.left * pixelRatio,
      top: e.top * pixelRatio,
      right: e.right * pixelRatio,
      bottom: e.bottom * pixelRatio,
    );
    tester.view
      ..physicalSize = size * pixelRatio
      ..devicePixelRatio = pixelRatio
      ..viewPadding = pad(insets)
      ..padding = pad(keyboard > 0 ? insets.copyWith(bottom: 0) : insets)
      ..viewInsets = FakeViewPadding(bottom: keyboard * pixelRatio);
    addTearDown(tester.view.reset);
  }
}

const devices = [
  Device('fold cover', Size(280, 653), TargetPlatform.android,
      insets: EdgeInsets.only(top: 24, bottom: 24)),
  Device('iPhone SE', Size(320, 568), TargetPlatform.iOS,
      insets: EdgeInsets.only(top: 20)),
  Device('iPhone SE, large text', Size(320, 568), TargetPlatform.iOS,
      insets: EdgeInsets.only(top: 20), textScale: 1.35),
  Device('small Android, large text', Size(360, 640), TargetPlatform.android,
      insets: EdgeInsets.only(top: 24, bottom: 48), textScale: 1.35),
  Device('iPhone', Size(393, 852), TargetPlatform.iOS,
      insets: EdgeInsets.only(top: 59, bottom: 34)),
  Device('large Android', Size(432, 960), TargetPlatform.android,
      insets: EdgeInsets.only(top: 36, bottom: 24)),
  Device('small landscape', Size(568, 320), TargetPlatform.android,
      insets: EdgeInsets.only(top: 24, right: 48)),
  Device('iPhone landscape, large text', Size(852, 393), TargetPlatform.iOS,
      insets: EdgeInsets.fromLTRB(59, 0, 59, 21), textScale: 1.35),
  Device('tablet', Size(820, 1180), TargetPlatform.iOS,
      insets: EdgeInsets.only(top: 24, bottom: 20)),
  Device('tablet landscape', Size(1280, 800), TargetPlatform.android,
      insets: EdgeInsets.only(top: 24, bottom: 24)),
  Device('iPhone SE with keyboard', Size(320, 568), TargetPlatform.iOS,
      insets: EdgeInsets.only(top: 20), textScale: 1.35, keyboard: 253),
];

/// A page or sheet to check. [then] runs once [build] has loaded.
class TestPage {
  const TestPage(this.name, this.role, this.build, [this.then]);

  final String name;
  final String? role;
  final Widget Function(AppDependencies deps) build;
  final Future<void> Function(WidgetTester tester, AppDependencies deps)? then;
}

// ---------------------------------------------------------------- data

const _longBrand = 'Shri Balaji Sweets & Restaurants Private Limited';
const _longTitle =
    'Festive season Reels for our newly opened flagship store in Chandigarh';
const _longCity = 'Thiruvananthapuram';
const _paragraph =
    'We want creators who love local food to visit, taste the full menu and '
    'show honest reactions with a clear call to visit us this weekend. ';

final _niches = [
  niche('food', 'Food'),
  niche('fashion', 'Fashion & Lifestyle'),
  niche('tech', 'Technology'),
  niche('beauty', 'Beauty & Skincare'),
  niche('travel', 'Travel & Hospitality'),
  niche('fitness', 'Health & Fitness'),
];

final _catalog = {
  'niches': _niches,
  'serviceCategories': [
    category('reel', 'Instagram Reel'),
    category('story', 'Instagram Story'),
    category('post', 'Instagram Post'),
    category('combo', 'Reel, Story and Post combo'),
    category('ugc', 'User generated content'),
  ],
  'languages': ['Hindi', 'English', 'Punjabi', 'Malayalam', 'Tamil', 'Gujarati'],
  'states': ['Punjab', 'Delhi', 'Kerala'],
};

Json _listing(String id) => {
  ...listing(id, followers: 12500000, price: 123456750),
  'niches': _niches.sublist(1, 5),
  'city': _longCity,
  'state': 'Kerala',
  'languages': ['Hindi', 'English', 'Malayalam'],
  'bio': _paragraph * 3,
  'engagementRate': 0.128,
  'averageViews': 8900000,
  'completedOrders': 1240,
};

Json _service(String id, {String status = 'active'}) => {
  ...service(id, status: status, price: 123456750),
  'title': 'Cinematic Reel with a voice-over and two outfit changes',
  'deliveryDays': 30,
  'revisionsIncluded': 3,
};

Json _campaign(String id, {String status = 'open'}) => {
  ...campaignJson(id, status: status, applicants: 128),
  'brand': {'name': _longBrand},
  'title': _longTitle,
  'description': _paragraph * 4,
  'niches': _niches,
  'city': _longCity,
  'languages': ['Hindi', 'English', 'Malayalam'],
  'links': ['https://www.instagram.com/reel/a-very-long-reference-link-indeed/'],
  'budgetMinPaise': 123456700,
  'budgetMaxPaise': 987654300,
  'creatorsNeeded': 25,
};

Json _application(String id, String status) => {
  ...applicationJson(id, status: status),
  'creator': _listing('cr1'),
  'campaign': _campaign('cp1'),
  'pitch': _paragraph * 2,
  'pricePaise': 123456750,
  'deliveryDays': 30,
  'revisionsIncluded': 3,
};

Json _order(String id, String status, List<String> actions) => {
  ...orderJson(id, status: status, actions: actions),
  'number': 'INF-2026-000123456',
  'service': {
    'id': 's1',
    'title': 'Cinematic Reel with a voice-over and two outfit changes',
    'category': category('reel', 'Instagram Reel'),
  },
  'brand': {'name': _longBrand},
  'creator': {'id': 'cr1', 'name': 'Harpreet Kaur Dhillon Photography'},
  'campaign': {'id': 'cp1', 'title': _longTitle},
  'totalPaise': 123456750,
  'bookingAmountPaise': 61728375,
  'balancePaise': 61728375,
  'brief': {
    'requirements': _paragraph * 3,
    'links': ['https://www.instagram.com/reel/a-very-long-reference-link-indeed/'],
  },
  'revisionsIncluded': 3,
  'revisionsUsed': 1,
  'late': true,
  'paymentId': 'p1',
  'drafts': [
    {
      'id': 'd1',
      'url': 'https://drive.google.com/file/d/1a2b3c4d5e6f7g8h9i0j/view',
      'note': _paragraph,
      'feedback': _paragraph,
      'status': 'revision_requested',
      'submittedAt': DateTime.now().toUtc().toIso8601String(),
      'files': [
        {
          'index': 0,
          'fileName': 'final_cut_with_voice_over_and_subtitles_v7_export.mp4',
          'sizeBytes': 123456789,
        },
      ],
    },
  ],
  'timeline': [
    for (final label in ['Booking paid by the brand', 'Creator accepted'])
      {
        'label': label,
        'note': _paragraph,
        'at': DateTime.now().toUtc().toIso8601String(),
      },
  ],
};

Json _profile({String status = 'approved'}) => {
  ...profileJson(status: status, listed: status == 'approved'),
  'creator': {
    ...profileJson(status: status)['creator'] as Map,
    'name': 'Harpreet Kaur Dhillon Photography',
    'bio': _paragraph * 2,
    'niches': _niches.sublist(0, 5),
    'city': _longCity,
    'state': 'Kerala',
    'languages': ['Hindi', 'English', 'Malayalam'],
    'followers': 12500000,
    'engagementRate': 0.128,
  },
  'checklist': [
    for (final (i, label) in [
      'Bio of at least 50 characters',
      'Verify your Instagram account',
      'Add a service with a price',
      'Add a payout account',
    ].indexed)
      {'key': 'k$i', 'label': label, 'done': i.isEven},
  ],
};

/// The fake API filled with the longest content a screen may have to show.
FakeBackend longBackend({String profileStatus = 'approved'}) {
  final backend = FakeBackend();
  void get(String path, Object? body) => backend.on('GET $path', (_) => body);
  get('/catalog', _catalog);
  get('/discovery/filters', {
    'cities': [_longCity, 'Mohali', 'Chandigarh', 'New Delhi', 'Visakhapatnam'],
  });
  get('/discovery/creators', {
    'items': [for (var i = 1; i <= 5; i++) _listing('cr$i')],
    'total': 5,
    'page': 1,
    'hasMore': false,
  });
  get('/discovery/creators/cr1', {
    'creator': _listing('cr1'),
    'services': [_service('s1'), _service('s2')],
    'recentPosts': [
      for (var i = 0; i < 4; i++)
        {'id': 'm$i', 'mediaType': 'VIDEO', 'likeCount': 1250000, 'views': 98000000},
    ],
  });
  get('/discovery/creators/cr1/reviews', {
    'items': [
      for (var i = 0; i < 3; i++)
        {
          'id': 'r$i',
          'brandName': _longBrand,
          'rating': 4,
          'comment': _paragraph,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        },
    ],
    'average': 4.6,
    'count': 3,
  });
  get('/cart', cartJson([
    for (final (i, available) in [true, false].indexed)
      {
        'serviceId': 's$i',
        'service': {..._service('s$i'), 'creator': _listing('cr1')},
        'pricePaise': 123456750,
        'available': available,
      },
  ]));
  final orders = [
    _order('o1', 'pending_acceptance', ['accept', 'decline']),
    _order('o2', 'in_progress', ['submit_draft', 'cancel', 'dispute']),
    _order('o3', 'in_review', ['approve', 'request_revision', 'dispute']),
    _order('o4', 'awaiting_payment', ['pay_balance', 'cancel']),
    _order('o5', 'completed', ['review']),
  ];
  get('/orders', {'items': orders});
  for (final order in orders) {
    get('/orders/${order['id']}', order);
  }
  get('/notifications', {
    'items': [
      for (var i = 0; i < 3; i++)
        {
          'id': 'n$i',
          'title': '$_longBrand wants to book you',
          'body': _paragraph,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        },
    ],
    'unreadCount': 128,
  });
  get('/notifications/unread-count', {'count': 128});
  get('/campaigns/mine', {
    'items': [_campaign('cp1'), _campaign('cp2', status: 'pending_review')],
  });
  get('/campaigns/mine/cp1', {
    'campaign': _campaign('cp1'),
    'applications': [
      _application('a1', 'pending'),
      _application('a2', 'shortlisted'),
      _application('a3', 'hired'),
    ],
  });
  get('/campaigns/open', {
    'items': [_campaign('cp1'), _campaign('cp3'), _campaign('cp4')],
  });
  get('/campaigns/open/cp1', {
    'campaign': _campaign('cp1'),
    'application': _application('a1', 'pending'),
  });
  get('/campaigns/open/cp3', {'campaign': _campaign('cp3')});
  get('/campaigns/my-applications', {
    'items': [_application('a1', 'pending'), _application('a2', 'shortlisted')],
  });
  get('/creators/me', _profile(status: profileStatus));
  get('/creator-services/mine', {
    'items': [_service('s1'), _service('s2', status: 'paused')],
  });
  get('/instagram/status', {
    'connected': true,
    'followers': 12500000,
    'provider': 'mock',
    'connection': {
      'username': 'harpreet.kaur.dhillon.photography',
      'name': 'Harpreet Kaur Dhillon Photography',
      'accountType': 'MEDIA_CREATOR',
      'status': 'active',
      'mediaCount': 12800,
      'engagementRateBp': 1274,
      'avgLikes': 1250000,
      'lastSyncedAt': DateTime.now().toUtc().toIso8601String(),
    },
    'verification': {'status': 'pending', 'method': 'instagram'},
    'insights': {
      'reach': 52000000,
      'views': 140000000,
      'accountsEngaged': 4100000,
      'totalInteractions': 9800000,
    },
    'recentMedia': [
      for (var i = 0; i < 7; i++)
        {'igMediaId': 'm$i', 'mediaType': 'VIDEO', 'likeCount': 1250000},
    ],
  });
  get('/payouts/account', {
    'account': {
      'accountHolderName': 'Harpreet Kaur Dhillon Photography',
      'accountNumberLast4': '4321',
      'ifsc': 'HDFC0001234',
    },
  });
  get('/payouts/earnings', {
    'totals': {
      'earnedPaise': 1234567800,
      'paidPaise': 987654300,
      'owedPaise': 246913500,
    },
    'orders': [
      for (var i = 0; i < 3; i++)
        {
          'title': _longTitle,
          'amountPaise': 123456750,
          'status': 'awaiting_payout_release',
          'completedAt': DateTime.now().toUtc().toIso8601String(),
        },
    ],
  });
  get('/contact', {
    'business': {
      'email': 'partnerships.and.support@influnza-example.com',
      'phone': '+91 98765 43210',
      'address': _paragraph,
    },
  });
  return backend;
}

// --------------------------------------------------------------- pages

/// Opens a sheet or dialog over an empty page.
TestPage _over(
  String name,
  String role,
  Future<void> Function(BuildContext context, AppDependencies deps) open,
) => TestPage(name, role, (_) => const Scaffold(body: SizedBox.expand()), (
  tester,
  deps,
) async {
  await tester.runAsync(deps.catalog.catalog);
  // Completes when the sheet closes, which it does not here.
  open(tester.element(find.byType(Scaffold)), deps).ignore();
  await tester.pump(const Duration(milliseconds: 100));
});

Future<void> Function(WidgetTester, AppDependencies) _tab(String label) =>
    (tester, _) => tester.tap(
      find.descendant(
        of: find.byType(AppNavBar),
        matching: find.bySemanticsLabel(RegExp('^$label')),
      ).last,
      warnIfMissed: false,
    );

Future<void> Function(WidgetTester, AppDependencies) _segment(String label) =>
    (tester, _) async {
      final target = find.text(label).first;
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target, warnIfMissed: false);
    };

BuyerViewModel _buyer(AppDependencies deps) => BuyerViewModel(
  deps.buyer,
  deps.catalog,
  deps.orders,
  isSignedIn: () => true,
)..load();

final _creatorListing = CreatorListing.fromJson(_listing('cr1'));

final pages = <TestPage>[
  TestPage('splash', null, (_) => const SplashScreen()),
  TestPage('onboarding', null, (_) => const OnboardingScreen()),
  TestPage('login', null, (_) => const PhoneLoginScreen()),
  TestPage(
    'code',
    null,
    (_) => const OtpVerificationScreen(
      sent: SentCode(
        phone: '9876543210',
        role: UserRole.creator,
        challenge: OtpChallenge(devCode: '123456'),
      ),
    ),
  ),
  TestPage(
    'sign up',
    null,
    (_) => const SignUpScreen(phone: '9876543210', signupToken: 'x'),
  ),
  TestPage('about', null, (_) => const AboutScreen(role: UserRole.creator)),
  TestPage('guest brand profile', null, (_) => const BuyerHomeScreen(), _tab('Profile')),
  TestPage('guest cart', null, (_) => const BuyerHomeScreen(), _tab('Cart')),
  // Creator.
  TestPage('creator home', 'creator', (_) => const CreatorHomeScreen()),
  for (final tab in ['Campaigns', 'Bookings', 'Profile'])
    TestPage('creator ${tab.toLowerCase()}', 'creator', (_) => const CreatorHomeScreen(), _tab(tab)),
  TestPage('instagram details', 'creator', (_) => const CreatorHomeScreen(), (
    tester,
    deps,
  ) async {
    await _tab('Profile')(tester, deps);
    await tester.pumpAndSettle();
    await _segment('View Details')(tester, deps);
  }),
  TestPage('creator settings', 'creator', (_) => const CreatorSettingsScreen()),
  TestPage('creator setup', 'creator', (_) => const CreatorSetupScreen()),
  TestPage('earnings', 'creator', (_) => const EarningsScreen()),
  for (final id in ['cp1', 'cp3'])
    TestPage(
      'creator campaign $id',
      'creator',
      (deps) => CreatorCampaignScreen(
        campaignId: id,
        viewModel: CreatorCampaignsViewModel(deps.campaigns)..load(),
      ),
    ),
  for (final id in ['o1', 'o2'])
    TestPage('creator order $id', 'creator', (_) => OrderDetailScreen(orderId: id)),
  _over('edit profile sheet', 'creator', (context, deps) => showProfileSheet(
    context,
    catalog: deps.catalog.cached,
    profile: CreatorProfile.fromJson(_profile()),
    onSave: (_) async => null,
  )),
  _over('service sheet', 'creator', (context, deps) =>
      showAddServiceSheet(context, CreatorViewModel(deps.creator, deps.orders))),
  _over('draft sheet', 'creator', (context, deps) => showSubmitDraftSheet(
    context,
    CreatorViewModel(deps.creator, deps.orders),
    order: Order.fromJson(_order('o2', 'in_progress', ['submit_draft'])),
  )),
  _over('apply sheet', 'creator', (context, deps) => showApplySheet(
    context,
    CreatorCampaignsViewModel(deps.campaigns),
    Campaign.fromJson(_campaign('cp3')),
  )),
  // Brand.
  TestPage('brand home', 'buyer', (_) => const BuyerHomeScreen()),
  for (final tab in ['Campaigns', 'Cart', 'Profile'])
    TestPage('brand ${tab.toLowerCase()}', 'buyer', (_) => const BuyerHomeScreen(), _tab(tab)),
  TestPage('brand search', 'buyer', (_) => const BuyerHomeScreen(),
      _segment('Search creators by niche or city')),
  for (final (tab, open) in [
    ('Services', null),
    ('Posts', _segment('Posts')),
    ('Reviews', _segment('Reviews')),
    ('About', _segment('About')),
  ])
    TestPage(
      'creator detail $tab',
      'buyer',
      (deps) => CreatorDetailScreen(creator: _creatorListing, viewModel: _buyer(deps)),
      open,
    ),
  TestPage(
    'brand campaign',
    'buyer',
    (deps) => BuyerCampaignScreen(
      campaignId: 'cp1',
      viewModel: BuyerCampaignsViewModel(deps.campaigns, deps.payments)..load(),
      onOpenCreator: (_) {},
      onEdit: (_) {},
      onOpenOrder: (_) {},
    ),
  ),
  TestPage(
    'post requirement',
    'buyer',
    (_) => PostRequirementScreen(
      catalog: Catalog.fromJson(_catalog),
      cities: const [_longCity, 'Mohali'],
      onPublish: (_) async => Campaign.fromJson(_campaign('cp1')),
    ),
  ),
  for (final id in ['o3', 'o4', 'o5'])
    TestPage('brand order $id', 'buyer', (_) => OrderDetailScreen(orderId: id)),
  _over('filter sheet', 'buyer', (context, deps) =>
      showFilterSheet(context, _buyer(deps))),
  _over('notifications sheet', 'buyer', (context, deps) =>
      showNotificationsSheet(context, deps.notifications)),
  _over('contact sheet', 'buyer', (context, _) => showContactSheet(context)),
  _over('sign-in sheet', 'buyer', (context, _) => showBuyerSignInSheet(
    context,
    title: 'Sign in to book',
    message: _paragraph,
  )),
  _over('success sheet', 'buyer', (context, _) => showSuccessSheet(
    context,
    title: 'Payment processing',
    message: _paragraph,
    actionLabel: 'View my orders',
  )),
  _over('sign-out dialog', 'buyer', (context, _) => signOut(context)),
  _over('confirm dialog', 'buyer', (context, _) => showConfirmDialog(
    context,
    icon: Icons.delete_outline_rounded,
    title: 'Close this campaign?',
    message: _paragraph,
    confirmLabel: 'Close campaign',
    destructive: true,
  )),
];

/// Shows [page] on [device], fully loaded.
Future<void> openPage(
  WidgetTester tester,
  TestPage page,
  Device device, {
  ThemeData? theme,
  Key? boundary,
}) async {
  final backend = longBackend(
    profileStatus: page.name == 'creator setup' ? 'draft' : 'approved',
  );
  final deps = backend.dependencies();
  if (page.role case final role?) {
    await tester.runAsync(() => signIn(backend, deps, role));
  }
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundary,
      child: AppScope(
        dependencies: deps,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme ?? AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(device.textScale)),
            child: child!,
          ),
          home: page.build(deps),
        ),
      ),
    ),
  );
  if (page.name == 'splash') {
    await tester.pump(const Duration(seconds: 2));
    return;
  }
  await tester.pumpAndSettle();
  await page.then?.call(tester, deps);
  await tester.pumpAndSettle();
}
