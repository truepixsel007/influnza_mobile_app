import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/app.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/core/theme/app_typography.dart';
import 'package:influnza_app/models/order.dart';
import 'package:influnza_app/models/user_role.dart';
import 'package:influnza_app/views/auth/otp_verification_screen.dart';
import 'package:influnza_app/views/auth/phone_login_screen.dart';
import 'package:influnza_app/views/auth/sign_up_screen.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';
import 'package:influnza_app/views/onboarding/onboarding_screen.dart';
import 'package:influnza_app/views/orders/order_detail_screen.dart';
import 'package:influnza_app/views/splash/splash_screen.dart';
import 'package:influnza_app/views/verification/creator_setup_screen.dart';

import 'support/fake_backend.dart';

void _useScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Pumps [screen] over [deps], or over a fresh fake backend.
Future<AppDependencies> _pumpScreen(
  WidgetTester tester,
  Widget screen, {
  FakeBackend? backend,
  AppDependencies? deps,
  String? signedInAs,
  double textScale = 1,
}) async {
  final api = backend ?? FakeBackend();
  final dependencies = deps ?? api.dependencies();
  if (signedInAs != null && !dependencies.session.isSignedIn) {
    await tester.runAsync(() => signIn(api, dependencies, signedInAs));
  }
  addTearDown(dependencies.dispose);
  await tester.pumpWidget(
    AppScope(
      dependencies: dependencies,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return dependencies;
}

/// Every run of text uses the bundled font.
void _expectBrandFont(WidgetTester tester) {
  for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
    final root = text.text;
    root.visitChildren((span) {
      if (span is! TextSpan || (span.text ?? '').trim().isEmpty) return true;
      final style = root.style?.merge(span.style) ?? span.style!;
      if (style.fontFamily?.contains('Icons') ?? false) return true;
      expect(style.fontFamily, AppTypography.fontFamily, reason: '“${span.text}”');
      return true;
    });
  }
}

Future<void> _tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// The open page's vertical lists, leaving out the tab pager around them.
final _pageLists = find.byWidgetPredicate(
  (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
);

void main() {
  testWidgets('splash shows the brand, then opens onboarding without a session', (
    tester,
  ) async {
    _useScreen(tester, const Size(390, 844));
    final deps = FakeBackend().dependencies();
    addTearDown(deps.dispose);
    await tester.pumpWidget(InflunzaApp(dependencies: deps));
    expect(find.text('INFLUNZA'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('onboarding sends brands to the brand sign-in', (tester) async {
    _useScreen(tester, const Size(390, 844));
    await _pumpScreen(tester, const OnboardingScreen());
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I want to book creators'));
    await tester.pumpAndSettle();
    final login = tester.widget<PhoneLoginScreen>(find.byType(PhoneLoginScreen));
    expect(login.initialRole, UserRole.buyer);
    expect(find.text('Browse creators without signing in'), findsNothing);
  });

  for (final (role, apiRole, home) in [
    (UserRole.creator, 'creator', CreatorHomeScreen),
    (UserRole.buyer, 'buyer', BuyerHomeScreen),
  ]) {
    testWidgets('${role.label}: OTP from the API, wrong code, right code, home', (
      tester,
    ) async {
      _useScreen(tester, const Size(390, 844));
      final backend = FakeBackend();
      backend
        ..on('POST /auth/login', (_) => {'otp': {'devCode': '123456'}})
        ..on('POST /auth/verify-otp', (r) => backend.bodyOf(r)['code'] == '123456'
            ? {'accessToken': 'a', 'user': userJson(apiRole)}
            : Reply.error(400, 'INVALID_OTP', 'That code doesn’t match.'));
      await _pumpScreen(tester, PhoneLoginScreen(initialRole: role), backend: backend);

      await tester.enterText(find.byType(TextField), '98765 43210');
      await _tapText(tester, 'Send OTP');
      expect(find.byType(OtpVerificationScreen), findsOneWidget);
      expect(find.textContaining('123456'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '000000');
      await tester.pumpAndSettle();
      expect(find.text('That code doesn’t match.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Number verified'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(home), findsOneWidget);
    });
  }

  /// Every number gets a code, and this one has no account.
  FakeBackend newNumberBackend() => FakeBackend()
    ..on('POST /auth/login', (_) => {'otp': {'devCode': '111111'}})
    ..on('POST /auth/verify-otp', (_) => {'signup': {'signupToken': 'pass-1'}});

  Future<void> reachSignUp(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), '62395 94641');
    await _tapText(tester, 'Send OTP');
    await tester.enterText(find.byType(TextField), '111111');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('One more step'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('+91 62395 94641 is verified'), findsOneWidget);
  }

  testWidgets('a new creator verifies, signs up and opens setup', (tester) async {
    _useScreen(tester, const Size(390, 844));
    final backend = newNumberBackend()
      ..on('POST /auth/complete-signup', (_) => {'accessToken': 'a', 'user': userJson('creator')})
      ..on('GET /creators/me', (_) => profileJson(status: 'draft', listed: false))
      ..on('GET /instagram/status', (_) => {'connected': false})
      ..on('GET /payouts/account', (_) => const Reply(404, null));
    final deps = await _pumpScreen(tester, const PhoneLoginScreen(), backend: backend);
    await reachSignUp(tester);
    expect(deps.session.isSignedIn, isFalse);

    await _tapText(tester, 'Create account');
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(backend.calls('POST /auth/complete-signup'), isEmpty);

    await tester.enterText(find.byType(TextField), ' Asha Kaur ');
    await _tapText(tester, 'Create account');
    expect(
      backend.bodyOf(backend.calls('POST /auth/complete-signup').single),
      {'signupToken': 'pass-1', 'role': 'creator', 'name': 'Asha Kaur'},
    );
    expect(deps.session.isSignedIn, isTrue);
    expect(find.byType(CreatorSetupScreen), findsOneWidget);
  });

  testWidgets('a new number can pick Brand on the sign-up screen', (tester) async {
    _useScreen(tester, const Size(390, 844));
    final backend = newNumberBackend()
      ..on('POST /auth/complete-signup', (_) => {'accessToken': 'a', 'user': userJson('buyer')});
    await _pumpScreen(tester, const PhoneLoginScreen(), backend: backend);
    await reachSignUp(tester);

    await _tapText(tester, 'Brand');
    await tester.enterText(find.byType(TextField), 'Chai Co');
    await _tapText(tester, 'Create account');
    expect(
      backend.bodyOf(backend.calls('POST /auth/complete-signup').single)['role'],
      'buyer',
    );
    expect(find.byType(BuyerHomeScreen), findsOneWidget);
  });

  testWidgets('an expired sign-up goes back for a new code, number kept', (
    tester,
  ) async {
    _useScreen(tester, const Size(390, 844));
    final backend = newNumberBackend()
      ..on('POST /auth/complete-signup', (_) => Reply.error(
        401,
        'SIGNUP_SESSION_INVALID',
        'Your sign-up session has expired.',
      ));
    await _pumpScreen(tester, const PhoneLoginScreen(), backend: backend);
    await reachSignUp(tester);
    await tester.enterText(find.byType(TextField), 'Asha Kaur');
    await _tapText(tester, 'Create account');
    expect(find.text('Your sign-up session has expired.'), findsOneWidget);
    expect(find.text('Create account'), findsNothing);

    await _tapText(tester, 'Get a new code');
    expect(find.byType(PhoneLoginScreen), findsOneWidget);
    expect(find.text('62395 94641'), findsOneWidget);
  });

  testWidgets('a suspended account sees why no code was sent', (tester) async {
    _useScreen(tester, const Size(390, 844));
    final backend = FakeBackend()
      ..on('POST /auth/login', (_) => Reply.error(
        403,
        'ACCOUNT_SUSPENDED',
        'Your account is suspended.',
      ));
    await _pumpScreen(tester, const PhoneLoginScreen(), backend: backend);
    await tester.enterText(find.byType(TextField), '9876543210');
    await _tapText(tester, 'Send OTP');
    expect(find.text('Your account is suspended.'), findsOneWidget);
    expect(find.byType(OtpVerificationScreen), findsNothing);
  });

  testWidgets('guests browse creators and are asked to sign in to add to cart', (
    tester,
  ) async {
    _useScreen(tester, const Size(390, 844));
    final deps = await _pumpScreen(tester, const BuyerHomeScreen());
    expect(find.text('Food creator'), findsWidgets);

    await tester.tap(find.text('Food creator').first);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Add');
    expect(find.text('Sign in to book'), findsOneWidget);
    expect(deps.cart.isEmpty, isTrue);
  });

  testWidgets('a signed-in brand adds a service to the server cart', (tester) async {
    _useScreen(tester, const Size(390, 844));
    final backend = FakeBackend();
    final deps = await _pumpScreen(
      tester,
      const BuyerHomeScreen(),
      backend: backend,
      signedInAs: 'buyer',
    );
    await tester.tap(find.text('Food creator').first);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Add');

    expect(backend.bodyOf(backend.calls('POST /cart/items').single), {'serviceId': 's1'});
    expect(deps.cart.contains('s1'), isTrue);
    expect(find.text('In cart'), findsOneWidget);
    expect(find.textContaining('View cart'), findsOneWidget);
  });

  testWidgets('a creator accepts a booking from the Bookings tab', (tester) async {
    _useScreen(tester, const Size(390, 844));
    final backend = FakeBackend();
    backend
      ..on('GET /orders', (_) => {'items': [orderJson('o1')]})
      ..on('POST /orders/o1/accept', (_) => {
        'order': orderJson('o1', status: 'in_progress', actions: ['submit_draft']),
      });
    await _pumpScreen(
      tester,
      const CreatorHomeScreen(),
      backend: backend,
      signedInAs: 'creator',
    );
    expect(find.text('Chai Co wants to book you'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Bookings').last);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Accept');

    expect(backend.calls('POST /orders/o1/accept'), hasLength(1));
    expect(find.text('No new requests'), findsOneWidget);
  });

  testWidgets('a brand approves a draft from the order screen', (tester) async {
    _useScreen(tester, const Size(390, 844));
    final backend = FakeBackend();
    final review = orderJson(
      'o2',
      status: 'draft_submitted',
      actions: ['approve', 'request_revision'],
    )..['drafts'] = [
        {'id': 'd1', 'url': 'https://drive.example.com/draft', 'note': 'First cut'},
      ];
    Order? changed;
    backend
      ..on('GET /orders/o2', (_) => {'order': review})
      ..on('POST /orders/o2/approve', (_) => {
        'order': orderJson('o2', status: 'approved', actions: []),
      });
    await _pumpScreen(
      tester,
      OrderDetailScreen(orderId: 'o2', onChanged: (o) => changed = o),
      backend: backend,
      signedInAs: 'buyer',
    );
    expect(find.text('First cut'), findsOneWidget);

    await _tapText(tester, 'Approve');
    expect(find.text('Approve this draft?'), findsOneWidget);
    await tester.tap(find.text('Approve').last);
    await tester.pumpAndSettle();
    expect(backend.calls('POST /orders/o2/approve'), hasLength(1));
    expect(changed?.status, OrderStatus.approved);
  });

  testWidgets('a failed load shows the API message and retries', (tester) async {
    _useScreen(tester, const Size(390, 844));
    final backend = FakeBackend();
    var fail = true;
    backend.on('GET /creators/me', (_) => fail
        ? Reply.error(503, 'UNAVAILABLE', 'We’re down for maintenance.')
        : profileJson());
    await _pumpScreen(
      tester,
      const CreatorHomeScreen(),
      backend: backend,
      signedInAs: 'creator',
    );
    expect(find.text('We’re down for maintenance.'), findsOneWidget);

    fail = false;
    await _tapText(tester, 'Try again');
    expect(find.text('We’re down for maintenance.'), findsNothing);
    expect(find.byType(CreatorHomeScreen), findsOneWidget);
  });

  // Overflow raises an exception in tests, so reaching the end is the check.
  for (final size in const [Size(320, 568), Size(390, 844)]) {
    for (final textScale in [1.0, 1.35]) {
      testWidgets('main screens fit ${size.width.toInt()}x${size.height.toInt()} '
          'at text scale $textScale', (tester) async {
        _useScreen(tester, size);
        for (final (screen, role, tabs) in <(Widget, String?, List<String>)>[
          (const OnboardingScreen(), null, []),
          (const PhoneLoginScreen(), null, []),
          (const SignUpScreen(phone: '9876543210', signupToken: 'x'), null, []),
          (const CreatorHomeScreen(), 'creator', ['Campaigns', 'Bookings', 'Profile']),
          (const BuyerHomeScreen(), 'buyer', ['Campaigns', 'Cart', 'Profile']),
        ]) {
          await _pumpScreen(tester, screen, signedInAs: role, textScale: textScale);
          for (final tab in [null, ...tabs]) {
            if (tab != null) {
              final button = find.bySemanticsLabel(tab).last;
              await tester.tap(button);
              await tester.pumpAndSettle();
            }
            _expectBrandFont(tester);
            for (var i = 0; i < 6 && _pageLists.evaluate().isNotEmpty; i++) {
              await tester.drag(_pageLists.first, const Offset(0, -500), warnIfMissed: false);
              await tester.pumpAndSettle();
            }
          }
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  }
}
