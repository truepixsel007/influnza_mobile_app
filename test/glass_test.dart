import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_colors.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/views/orders/order_detail_screen.dart';
import 'package:influnza_app/widgets/bottom_action_bar.dart';
import 'package:influnza_app/widgets/confirm_dialog.dart';
import 'package:influnza_app/widgets/glass_sheet.dart';
import 'package:influnza_app/widgets/liquid_glass.dart';

import 'support/fake_backend.dart';

/// WCAG contrast between two opaque colours.
double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  for (final (name, c) in [
    ('light', AppPalette.light),
    ('dark', AppPalette.dark),
  ]) {
    test('text on $name glass is easy to read over every light', () {
      for (final glow in [c.glowPurple, c.glowPink, c.glowLilac, c.glowBlue]) {
        for (final base in c.pageGradient.colors) {
          final page = Color.alphaBlend(glow, base);
          for (final glass in [c.card, c.cardEnd]) {
            final card = Color.alphaBlend(glass, page);
            final field = Color.alphaBlend(c.field, card);
            for (final behind in [card, field]) {
              for (final text in [c.ink, c.muted, c.accent, c.error]) {
                expect(
                  _contrast(text, behind),
                  greaterThanOrEqualTo(4.5),
                  reason: '$text on $behind',
                );
              }
            }
          }
        }
      }
    });
  }

  Future<BuildContext> pumpPage(WidgetTester tester, ThemeData theme) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(body: SizedBox.expand()),
      ),
    );
    return tester.element(find.byType(Scaffold));
  }

  testWidgets('a sheet is frosted glass, and closes by a tap outside', (
    tester,
  ) async {
    final page = await pumpPage(tester, AppTheme.light);
    showGlassSheet<void>(page, builder: (_) => const Text('In the sheet'));
    await tester.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.text('In the sheet'),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('In the sheet'), findsNothing);
  });

  testWidgets('a dialog blurs the page, and a tap outside means no', (
    tester,
  ) async {
    final page = await pumpPage(tester, AppTheme.dark);
    final answer = showConfirmDialog(
      page,
      icon: Icons.logout_rounded,
      title: 'Sure?',
      message: 'Really?',
      confirmLabel: 'Yes',
    );
    await tester.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.text('Sure?'),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(await answer, isFalse);
  });

  testWidgets('the sign-out dialog fits a small phone and answers once', (
    tester,
  ) async {
    final page = await pumpPage(tester, AppTheme.light);
    // Smaller than any phone in use, with the largest text the app allows.
    tester.view
      ..physicalSize = const Size(280, 420)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final answer = showConfirmDialog(
      page,
      icon: Icons.logout_rounded,
      title: 'Sign out?',
      message: 'You’ll need your phone number and a new code to sign in again.',
      confirmLabel: 'Sign Out',
      destructive: true,
      featured: true,
    );
    await tester.pumpAndSettle();
    Finder button(String label) =>
        find.ancestor(of: find.text(label), matching: find.byType(InkWell));
    expect(tester.getSize(button('Cancel')), tester.getSize(button('Sign Out')));

    await tester.ensureVisible(button('Sign Out'));
    await tester.pumpAndSettle();
    final spot = tester.getCenter(button('Sign Out'));
    await tester.tapAt(spot);
    await tester.tapAt(spot);
    await tester.pumpAndSettle();
    expect(await answer, isTrue);
    // A second answer would have closed the page as well.
    expect(find.text('Sign out?'), findsNothing);
    expect(page.mounted, isTrue);
  });

  Future<void> open(WidgetTester tester, String role, Widget home) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(top: 24, bottom: 24)
      ..viewPadding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.reset);
    final backend = FakeBackend()
      ..on(
        'GET /orders/o1',
        (_) => {...orderJson('o1'), 'requirements': 'Show our new menu. ' * 60},
      );
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await tester.runAsync(() => signIn(backend, deps, role));
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.light, home: home),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cards do not blur, so scrolling a page stays light', (
    tester,
  ) async {
    await open(tester, 'buyer', const BuyerHomeScreen());
    // The bar and its round button.
    expect(find.byType(LiquidGlass), findsNWidgets(2));
    expect(find.byType(BackdropFilter), findsNWidgets(2));
  });

  testWidgets('a page scrolls under the action bar and ends clear of it', (
    tester,
  ) async {
    await open(tester, 'creator', const OrderDetailScreen(orderId: 'o1'));
    final bar = tester.getRect(find.byType(BottomActionBar));
    final list = tester.getRect(find.byType(ListView));
    expect(list.bottom, greaterThan(bar.top));

    await tester.drag(find.byType(ListView), const Offset(0, -6000));
    await tester.pumpAndSettle();
    final space = tester.getRect(find.byType(BottomBarSpace));
    expect(space.top, lessThanOrEqualTo(bar.top));
  });

  testWidgets('a selected filter chip has a white label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: FilterChip(
            label: const Text('Food'),
            selected: true,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    final label = tester.renderObject<RenderParagraph>(find.text('Food'));
    expect(label.text.style!.color, Colors.white);
  });
}
