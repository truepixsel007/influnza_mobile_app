import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/app.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_colors.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/models/user_role.dart';
import 'package:influnza_app/viewmodels/theme_view_model.dart';
import 'package:influnza_app/views/about/about_screen.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';
import 'package:influnza_app/widgets/app_nav_bar.dart';

import 'support/fake_backend.dart';

/// WCAG contrast between two opaque colours.
double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  /// Opens the whole app as a signed-in creator or brand.
  Future<AppDependencies> openApp(WidgetTester tester, String role) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final backend = FakeBackend()
      ..on(
        'POST /auth/refresh',
        (_) => {'accessToken': 'a', 'user': userJson(role)},
      )
      ..on('GET /auth/me', (_) => {'user': userJson(role)});
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await tester.runAsync(() => signIn(backend, deps, role));
    await tester.pumpWidget(InflunzaApp(dependencies: deps));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    return deps;
  }

  Brightness brightnessOf(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(AppNavBar))).brightness;

  for (final (role, home) in [
    ('creator', CreatorHomeScreen),
    ('buyer', BuyerHomeScreen),
  ]) {
    testWidgets('$role: opens light, and the switch fades to dark', (
      tester,
    ) async {
      await openApp(tester, role);
      expect(find.byType(home), findsOneWidget);
      expect(brightnessOf(tester), Brightness.light);
      expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);

      // Between the bell and the avatar.
      final sun = tester.getCenter(find.byIcon(Icons.light_mode_rounded)).dx;
      final bell = find.byIcon(Icons.notifications_none_rounded).first;
      expect(tester.getCenter(bell).dx, lessThan(sun));
      expect(
        tester.getCenter(find.bySemanticsLabel('Open profile')).dx,
        greaterThan(sun),
      );

      await tester.tap(find.byTooltip('Switch to dark mode'));
      await tester.pump();
      await tester.pump(AppTheme.switchDuration ~/ 2);
      final halfway = tester.element(find.byType(AppNavBar)).colors;
      expect(halfway.darkness, inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(brightnessOf(tester), Brightness.dark);
      expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);
      expect(find.byIcon(Icons.light_mode_rounded), findsNothing);

      await tester.tap(find.byTooltip('Switch to light mode'));
      await tester.pumpAndSettle();
      expect(brightnessOf(tester), Brightness.light);
    });
  }

  testWidgets('dark mode chosen earlier is back after a restart', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({'dark_mode': 'true'});
    await openApp(tester, 'creator');
    expect(brightnessOf(tester), Brightness.dark);
  });

  test('the choice is saved', () async {
    final first = ThemeViewModel();
    await first.load();
    expect(first.isDark, isFalse);
    await first.toggle();

    final second = ThemeViewModel();
    await second.load();
    expect(second.isDark, isTrue);
    await second.toggle();

    final third = ThemeViewModel();
    await third.load();
    expect(third.isDark, isFalse);
  });

  for (final (name, c) in [
    ('light', AppPalette.light),
    ('dark', AppPalette.dark),
  ]) {
    test('text is easy to read in $name mode', () {
      for (final (text, behind) in [
        for (final page in [c.background, c.surface, c.surfaceTint])
          for (final text in [c.ink, c.muted, c.accent, c.error]) (text, page),
        (c.accent, c.lavender),
        (c.success, c.successSoft),
        (c.error, c.errorSoft),
        (c.warning, c.warningSoft),
        (Colors.white, c.snackBar),
      ]) {
        expect(
          _contrast(text, behind),
          greaterThanOrEqualTo(4.5),
          reason: '$text on $behind',
        );
      }
    });
  }

  testWidgets('Profile opens About us, which explains both sides', (
    tester,
  ) async {
    await openApp(tester, 'buyer');
    await tester.tap(
      find.descendant(
        of: find.byType(AppNavBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('About us'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsOneWidget);
    expect(find.text('1. Find a creator'), findsOneWidget);
    expect(find.text('Contact us').hitTestable(), findsOneWidget);

    await tester.tap(find.text('For creators'));
    await tester.pumpAndSettle();
    expect(find.text('1. Set your price'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsNothing);
    expect(find.byType(BuyerHomeScreen), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(390, 844), Size(1024, 768)]) {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('About us fits ${size.width.toInt()} wide, large text, '
          '${theme.brightness.name}', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.35)),
              child: child!,
            ),
            home: const AboutScreen(role: UserRole.creator),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('Contact us'), 200);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
