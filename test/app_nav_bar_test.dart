import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/widgets/app_nav_bar.dart';
import 'package:influnza_app/widgets/liquid_glass.dart';

const _screen = Size(393, 852);
const _labels = ['Home', 'Campaigns', 'Cart', 'Profile'];

/// Every place that makes up the bar: each tab's label and icon, and the glass
/// behind them.
Future<List<Rect>> _pumpBar(
  WidgetTester tester, {
  required TargetPlatform platform,
  required double bottomInset,
  ValueChanged<int>? onSelected,
  Size screen = _screen,
  double rightInset = 0,
}) async {
  tester.view
    ..physicalSize = screen
    ..devicePixelRatio = 1
    ..viewPadding = FakeViewPadding(bottom: bottomInset, right: rightInset)
    ..padding = FakeViewPadding(bottom: bottomInset, right: rightInset);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light.copyWith(platform: platform),
      home: Scaffold(
        extendBody: true,
        bottomNavigationBar: AppNavBar(
          items: const [
            NavItem('Home', Icons.home_outlined, Icons.home),
            NavItem('Campaigns', Icons.campaign_outlined, Icons.campaign),
            NavItem('Cart', Icons.shopping_bag_outlined, Icons.shopping_bag),
            NavItem('Profile', Icons.person_outline, Icons.person),
          ],
          selectedIndex: 0,
          onSelected: onSelected ?? (_) {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return [
    for (final label in _labels) tester.getRect(find.text(label)),
    for (final icon in tester.widgetList<Icon>(find.byType(Icon)))
      tester.getRect(find.byWidget(icon)),
    tester.getRect(find.byType(LiquidGlass)),
  ];
}

void main() {
  testWidgets('the bar is laid out the same on Android and iOS', (
    tester,
  ) async {
    final ios = await _pumpBar(
      tester,
      platform: TargetPlatform.iOS,
      bottomInset: 34,
    );
    final android = await _pumpBar(
      tester,
      platform: TargetPlatform.android,
      bottomInset: 34,
    );
    expect(android, ios);
  });

  for (final (name, inset) in [
    ('no system bar', 0.0),
    ('a gesture bar', 24.0),
    ('back, home and recents buttons', 48.0),
  ]) {
    testWidgets('on Android the bar sits clear of $name', (tester) async {
      final rects = await _pumpBar(
        tester,
        platform: TargetPlatform.android,
        bottomInset: inset,
      );
      final gap = _screen.height - rects.last.bottom;
      expect(gap, greaterThanOrEqualTo(10));
      // The gesture line ends 14 up; the bar must not crowd it.
      if (inset > 0) expect(gap, greaterThanOrEqualTo(24));
      // Buttons are tapped anywhere in their strip, so nothing may cover it.
      if (inset > 40) expect(gap, greaterThan(inset));
    });
  }

  for (final (name, screen, width) in [
    ('fills a small phone', const Size(320, 568), 296.0),
    ('fills a large phone', const Size(432, 960), 408.0),
    ('lines up with the page on a tablet', const Size(820, 1180), 596.0),
  ]) {
    testWidgets('the bar $name', (tester) async {
      final rects = await _pumpBar(
        tester,
        platform: TargetPlatform.android,
        bottomInset: 24,
        screen: screen,
      );
      expect(rects.last.width, width);
      expect(rects.last.center.dx, screen.width / 2);
    });
  }

  testWidgets('a notch on one side in landscape keeps the bar centred', (
    tester,
  ) async {
    final rects = await _pumpBar(
      tester,
      platform: TargetPlatform.android,
      bottomInset: 0,
      screen: const Size(740, 360),
      rightInset: 48,
    );
    expect(rects.last.center.dx, 370);
    expect(rects.last.right, lessThanOrEqualTo(740 - 48));
  });

  testWidgets('tabs still answer taps on Android', (tester) async {
    final taps = <int>[];
    await _pumpBar(
      tester,
      platform: TargetPlatform.android,
      bottomInset: 48,
      onSelected: taps.add,
    );
    for (final label in _labels) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(taps, [0, 1, 2, 3]);
  });
}
