import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/models/campaign.dart';
import 'package:influnza_app/models/catalog.dart';
import 'package:influnza_app/viewmodels/requirement_form_view_model.dart';
import 'package:influnza_app/views/buyer/post_requirement_screen.dart';

import 'support/fake_backend.dart';

/// A post as the live API sends it: its category and niches have no ids.
Json _livePost({Json? category}) => {
  ...campaignJson('cp1', status: 'pending_review'),
  'category': category ?? {'slug': 'reel', 'name': 'Instagram Reel'},
  'niches': [
    {'slug': 'food', 'name': 'Food'},
    {'slug': 'retired', 'name': 'Retired'},
  ],
};

void main() {
  final catalog = Catalog.fromJson(catalogJson);

  /// Opens the edit form on a phone, saving to [backend].
  Future<void> openForm(WidgetTester tester, FakeBackend backend, Json post) async {
    tester.view
      ..physicalSize = const Size(390, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await tester.runAsync(() => signIn(backend, deps, 'buyer'));
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(
          theme: AppTheme.light,
          home: PostRequirementScreen(
            catalog: catalog,
            cities: const [],
            editing: Campaign.fromJson(post),
            onPublish: (brief) => deps.campaigns.update('cp1', brief),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
  }

  testWidgets('saving an edited post sends the catalog’s ids', (tester) async {
    final backend = FakeBackend()
      ..on('PUT /campaigns/mine/cp1', (_) => {'campaign': _livePost()});
    await openForm(tester, backend, _livePost());
    await save(tester);
    final body = backend.bodyOf(backend.calls('PUT /campaigns/mine/cp1').single);
    expect(body['categoryId'], 'c_reel');
    expect(body['nicheIds'], ['n_food']);
  });

  testWidgets('a category the catalog no longer has must be picked again', (tester) async {
    final backend = FakeBackend();
    await openForm(
      tester,
      backend,
      _livePost(category: {'slug': 'old', 'name': 'Old'}),
    );
    await save(tester);
    expect(find.text('Pick what creators should make.').hitTestable(), findsOneWidget);
    expect(backend.calls('PUT /campaigns/mine/cp1'), isEmpty);
  });

  testWidgets('a refused save scrolls to the API’s reason', (tester) async {
    final backend = FakeBackend()
      ..on('PUT /campaigns/mine/cp1', (_) => const Reply(400, {
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'The request contains invalid fields',
          'details': [
            {'path': 'applyBy', 'message': 'Pick a later date'},
          ],
        },
      }));
    await openForm(tester, backend, _livePost());
    await save(tester);
    expect(find.text('Pick a later date').hitTestable(), findsOneWidget);
    expect(find.text('The request contains invalid fields'), findsNothing);
  });

  test('a new post keeps the category it was started with', () {
    final form = RequirementFormViewModel(
      (_) => throw UnimplementedError(),
      catalog: catalog,
      category: catalog.categories.last,
    );
    addTearDown(form.dispose);
    expect(form.category, catalog.categories.last);
  });
}
