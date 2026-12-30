import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/models/creator_listing.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/views/buyer/creator_card.dart';
import 'package:influnza_app/views/buyer/creator_detail_screen.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';
import 'package:influnza_app/widgets/empty_state.dart';
import 'package:influnza_app/widgets/motion.dart';
import 'package:influnza_app/widgets/skeleton.dart';
import 'package:influnza_app/widgets/theme_switch.dart';

import 'support/fake_backend.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  void useScreen(WidgetTester tester, [Size size = const Size(390, 844)]) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Follows the app's own light or dark mode.
  Future<void> open(WidgetTester tester, AppDependencies deps, Widget home) =>
      tester.pumpWidget(
        AppScope(
          dependencies: deps,
          child: ListenableBuilder(
            listenable: deps.theme,
            builder: (context, _) => MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: deps.theme.mode,
              home: home,
            ),
          ),
        ),
      );

  for (final (name, screen) in [
    ('buyer', const BuyerHomeScreen()),
    ('creator', const CreatorHomeScreen()),
  ]) {
    testWidgets('$name home shows a skeleton until its data is here', (
      tester,
    ) async {
      useScreen(tester);
      final backend = FakeBackend();
      final gate = Completer<void>();
      backend.hold = () => gate.future;
      final deps = backend.dependencies();
      addTearDown(deps.dispose);
      await open(tester, deps, screen);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(Skeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
      expect(find.text('INFLUNZA'), findsOneWidget);
    });
  }

  testWidgets('pulling to refresh keeps the home on screen', (tester) async {
    useScreen(tester);
    final deps = FakeBackend().dependencies();
    addTearDown(deps.dispose);
    await open(tester, deps, const BuyerHomeScreen());
    await tester.pumpAndSettle();
    await tester.fling(find.text('INFLUNZA'), const Offset(0, 400), 1000);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('INFLUNZA'), findsOneWidget);
    }
    await tester.pumpAndSettle();
  });

  testWidgets('a creator card shows rating, reach, city and price', (
    tester,
  ) async {
    useScreen(tester);
    final deps = FakeBackend().dependencies();
    addTearDown(deps.dispose);
    await open(tester, deps, const BuyerHomeScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    final card = find.byType(CreatorCard).first;
    for (final text in ['Food creator', '4.6', '52K', '4.8%', 'Mohali']) {
      expect(
        find.descendant(of: card, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(
      find.descendant(
        of: card,
        matching: find.text('From ₹5,000', findRichText: true),
      ),
      findsOneWidget,
    );

    // The picture flies to the profile, and back again.
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.byType(CreatorDetailScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(CreatorDetailScreen), findsNothing);
  });

  // Overflow raises an exception in tests.
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('a creator card fits a narrow phone with large text, '
        '${theme.brightness.name}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.35)),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => SizedBox(
                  width: 138,
                  height: CreatorCard.heightOf(context),
                  child: CreatorCard(
                    creator: CreatorListing.fromJson(
                      listing('x', followers: 12800000, price: 1234567800)
                        ..['city'] = 'Thiruvananthapuram'
                        ..['niches'] = [niche('art', 'Handmade art and craft')],
                    ),
                    isSaved: true,
                    onTap: () {},
                    onToggleSaved: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('no notifications: a picture and a helpful message', (
    tester,
  ) async {
    useScreen(tester);
    final backend = FakeBackend();
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await tester.runAsync(() => signIn(backend, deps, 'creator'));
    await open(tester, deps, const CreatorHomeScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications, 0 new'));
    await tester.pumpAndSettle();
    expect(find.text('You’re all caught up'), findsOneWidget);
    expect(
      tester.widget<EmptyState>(find.byType(EmptyState)).scene,
      EmptyScene.notifications,
    );
  });

  testWidgets('dark mode can be switched on from the profile', (tester) async {
    useScreen(tester);
    final deps = FakeBackend().dependencies();
    addTearDown(deps.dispose);
    await open(tester, deps, const BuyerHomeScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Profile').last);
    await tester.pumpAndSettle();

    Brightness brightness() =>
        Theme.of(tester.element(find.byType(DarkModeCard))).brightness;
    expect(brightness(), Brightness.light);
    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);
  });

  testWidgets('entrances are skipped when the phone removes animations', (
    tester,
  ) async {
    Widget page({required bool reduced}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: EntranceList(
          key: ValueKey(reduced),
          children: const [Text('Hi')],
        ),
      ),
    );
    double opacity() => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text('Hi'),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    await tester.pumpWidget(page(reduced: false));
    expect(opacity(), 0);
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await tester.pumpWidget(page(reduced: true));
    expect(opacity(), 1);
  });
}
