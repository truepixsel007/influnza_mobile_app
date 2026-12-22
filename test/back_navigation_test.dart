import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/views/auth/phone_login_screen.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/views/buyer/buyer_search_view.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';
import 'package:influnza_app/views/onboarding/onboarding_screen.dart';
import 'package:influnza_app/views/verification/creator_setup_screen.dart';
import 'package:influnza_app/widgets/app_nav_bar.dart';
import 'package:influnza_app/widgets/main_screen_back.dart';

import 'support/fake_backend.dart';

void main() {
  /// Times the app asked the system to close it.
  late int exits;

  Future<AppDependencies> pump(
    WidgetTester tester,
    Widget screen, {
    String? signedInAs,
  }) async {
    exits = 0;
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    final backend = FakeBackend();
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    if (signedInAs != null) {
      await tester.runAsync(() => signIn(backend, deps, signedInAs));
    }
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.light, home: screen),
      ),
    );
    await tester.pumpAndSettle();
    return deps;
  }

  /// Presses the system back button.
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(of: find.byType(AppNavBar), matching: find.text(label)),
    );
    await tester.pumpAndSettle();
  }

  int? tabOf(WidgetTester tester) =>
      tester.widget<AppNavBar>(find.byType(AppNavBar)).selectedIndex;

  for (final (role, home) in [
    ('creator', const CreatorHomeScreen() as Widget),
    ('buyer', const BuyerHomeScreen() as Widget),
  ]) {
    testWidgets('$role: back retraces the tabs, then asks before closing', (
      tester,
    ) async {
      await pump(tester, home, signedInAs: role);
      await openTab(tester, 'Campaigns');
      await openTab(tester, 'Profile');

      await back(tester);
      expect(tabOf(tester), 1);
      await back(tester);
      expect(tabOf(tester), 0);
      expect(find.text('Exit INFLUNZA?'), findsNothing);

      await back(tester);
      expect(find.text('Exit INFLUNZA?'), findsOneWidget);
      // Back again only closes the question.
      await back(tester);
      expect(find.text('Exit INFLUNZA?'), findsNothing);
      expect(exits, 0);

      await back(tester);
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(exits, 1);
    });
  }

  testWidgets('back leaves search for Home', (tester) async {
    await pump(tester, const BuyerHomeScreen());
    await tester.tap(find.text('Search creators by niche or city'));
    await tester.pumpAndSettle();
    expect(find.byType(BuyerSearchView).hitTestable(), findsOneWidget);
    await back(tester);
    expect(find.byType(BuyerSearchView).hitTestable(), findsNothing);
    expect(find.text('Exit INFLUNZA?'), findsNothing);
  });

  testWidgets('back steps through onboarding, and returns to it from sign-in', (
    tester,
  ) async {
    await pump(tester, const OnboardingScreen());
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I’m a creator'));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneLoginScreen), findsOneWidget);

    await back(tester);
    expect(find.text('I’m a creator'), findsOneWidget);
    await back(tester);
    expect(find.text('For businesses'), findsOneWidget);
    await back(tester);
    expect(find.text('For creators'), findsOneWidget);
    expect(exits, 0);
    await back(tester);
    expect(exits, 1);
  });

  testWidgets('back from sign-up setup opens the creator home', (tester) async {
    await pump(tester, const CreatorSetupScreen(), signedInAs: 'creator');
    await back(tester);
    expect(find.byType(CreatorHomeScreen), findsOneWidget);
    expect(exits, 0);
  });

  testWidgets('signing out asks first', (tester) async {
    final deps = await pump(
      tester,
      const CreatorHomeScreen(),
      signedInAs: 'creator',
    );
    await openTab(tester, 'Profile');
    Future<void> ask() async {
      await tester.scrollUntilVisible(
        find.text('Sign out'),
        200,
        scrollable: find.byType(Scrollable).hitTestable().last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out?'), findsOneWidget);
    }

    await ask();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(deps.session.isSignedIn, isTrue);
    expect(find.byType(CreatorHomeScreen), findsOneWidget);

    await ask();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(deps.session.isSignedIn, isFalse);
    expect(find.byType(PhoneLoginScreen), findsOneWidget);
  });

  test('a tab visited twice is retraced once', () {
    final history = TabHistory('home');
    history
      ..moved(from: 'home', to: 'a')
      ..moved(from: 'a', to: 'b')
      ..moved(from: 'b', to: 'a')
      ..moved(from: 'a', to: 'a');
    expect(history.before('a'), 'b');
    history.wentBack();
    expect(history.before('b'), 'home');
    history.moved(from: 'b', to: 'home');
    expect(history.before('home'), isNull);
  });
}
