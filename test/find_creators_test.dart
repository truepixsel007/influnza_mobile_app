import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/services/favourites_service.dart';
import 'package:influnza_app/viewmodels/buyer_view_model.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/views/buyer/buyer_search_view.dart';
import 'package:influnza_app/views/buyer/creator_card.dart';
import 'package:influnza_app/views/buyer/creator_detail_screen.dart';
import 'package:influnza_app/widgets/skeleton.dart';

import 'support/fake_backend.dart';

/// Two creators, filtered by niche as the API does.
FakeBackend _backend() => FakeBackend()
  ..on('GET /discovery/creators', (request) {
    final all = [
      listing('cr1'),
      listing('cr2')..['niches'] = [niche('fashion', 'Fashion')],
    ];
    final wanted = request.url.queryParameters['niche'];
    final found = [
      for (final c in all)
        if (wanted == null || ((c['niches'] as List).first as Map)['slug'] == wanted) c,
    ];
    return {'creators': found, 'total': found.length};
  });

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> openSearch(WidgetTester tester, AppDependencies deps) async {
    tester.view
      ..physicalSize = const Size(390, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.light,
          home: BuyerHomeScreen(key: UniqueKey()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('Search creators')).first);
    await tester.pumpAndSettle();
    expect(find.text('Find creators'), findsOneWidget);
  }

  Finder chip(String label) => find.widgetWithText(ChoiceChip, label);
  bool selected(WidgetTester tester, String label) =>
      tester.widget<ChoiceChip>(chip(label)).selected;

  testWidgets('a category tab selects itself and shows its creators', (tester) async {
    final deps = _backend().dependencies();
    addTearDown(deps.dispose);
    await openSearch(tester, deps);
    expect(selected(tester, 'All'), isTrue);
    expect(find.text('2 creators'), findsOneWidget);

    await tester.tap(chip('Fashion'));
    await tester.pump();
    expect(selected(tester, 'Fashion'), isTrue);
    expect(selected(tester, 'All'), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('1 creator'), findsOneWidget);
    expect(find.text('Fashion creator'), findsOneWidget);
    expect(find.text('Food creator'), findsNothing);

    await tester.tap(chip('Tech'));
    await tester.pumpAndSettle();
    expect(find.text('No creators match'), findsOneWidget);

    await tester.tap(chip('All'));
    await tester.pumpAndSettle();
    expect(selected(tester, 'All'), isTrue);
    expect(find.text('2 creators'), findsOneWidget);
  });

  testWidgets('the row of tabs moves only to bring the selected one into view', (tester) async {
    final slugs = [for (var i = 0; i < 12; i++) 'niche$i'];
    final backend = _backend()
      ..on('GET /catalog', (_) => {
        ...catalogJson,
        'niches': [for (final s in slugs) niche(s, 'Niche ${s.substring(5)}')],
      });
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await openSearch(tester, deps);
    final start = tester.getTopLeft(chip('All'));
    await tester.tap(chip('Niche 1'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(chip('All')), start);

    final vm = tester.widget<BuyerSearchView>(find.byType(BuyerSearchView)).viewModel;
    vm.updateFilter(vm.filter.withNiche(vm.niches.last));
    await tester.pumpAndSettle();
    expect(selected(tester, 'Niche 11'), isTrue);
    expect(tester.getRect(chip('Niche 11')).right, lessThanOrEqualTo(390));
  });

  testWidgets('creators of the last tab never show under the new one', (tester) async {
    final backend = _backend();
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await openSearch(tester, deps);

    final gate = Completer<void>();
    backend.hold = () => gate.future;
    await tester.tap(chip('Fashion'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Food creator'), findsNothing);
    expect(find.byType(Skeleton), findsOneWidget);

    // Nor when the search fails.
    backend.on('GET /discovery/creators', (_) => Reply.error(400, 'BAD', 'Search is down'));
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Search is down'), findsOneWidget);
    expect(find.byType(CreatorCard), findsNothing);
  });

  testWidgets('the heart fills at once, on the card and on the profile', (tester) async {
    final deps = _backend().dependencies();
    addTearDown(deps.dispose);
    await openSearch(tester, deps);

    final card = find.byType(CreatorCard).first;
    Finder heart(IconData icon) => find.descendant(of: card, matching: find.byIcon(icon));
    await tester.tap(heart(Icons.favorite_border_rounded));
    await tester.pumpAndSettle();
    expect(heart(Icons.favorite_rounded), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget, reason: 'only that creator');

    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(CreatorDetailScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Remove from saved'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_rounded), findsNothing);
  });

  testWidgets('favourites are still there when the app opens again', (tester) async {
    final deps = _backend().dependencies();
    addTearDown(deps.dispose);
    await openSearch(tester, deps);
    await tester.tap(find.byTooltip('Save creator').first);
    await tester.pumpAndSettle();
    await openSearch(tester, deps);
    expect(find.byTooltip('Remove from saved'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove from saved'));
    await tester.pumpAndSettle();
    await openSearch(tester, deps);
    expect(find.byTooltip('Remove from saved'), findsNothing);
  });

  test('each account has its own favourites, and a guest takes theirs along', () async {
    const service = FavouritesService();
    await service.save(null, {'a'});
    await service.save('u1', {'b'});
    expect(await service.loadSignedIn('u1'), {'a', 'b'});
    expect(await service.load('u1'), {'a', 'b'});
    expect(await service.load(null), isEmpty);
    expect(await service.loadSignedIn('u2'), isEmpty);
  });

  test('a heart tapped while the stored ones load is kept', () async {
    await const FavouritesService().save(null, {'a', 'b'});
    final deps = _backend().dependencies();
    addTearDown(deps.dispose);
    BuyerViewModel open() =>
        BuyerViewModel(deps.buyer, deps.catalog, deps.orders, isSignedIn: () => false);
    final vm = open();
    addTearDown(vm.dispose);
    await vm.toggleSaved('c');
    expect([for (final id in ['a', 'b', 'c']) vm.isSaved(id)], [true, true, true]);
    expect(await const FavouritesService().load(null), {'a', 'b', 'c'});
  });
}
