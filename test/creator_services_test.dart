import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';

import 'support/fake_backend.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('a service is paused, resumed and removed from its menu', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var status = 'active';
    final backend = FakeBackend();
    backend
      ..on('GET /creator-services/mine', (_) => {
        'items': [service('s1', status: status)],
      })
      ..on('PATCH /creator-services/s1/status', (r) {
        status = backend.bodyOf(r)['status'] as String;
        return const Reply(204);
      });
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await tester.runAsync(() => signIn(backend, deps, 'creator'));
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(theme: AppTheme.light, home: const CreatorHomeScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Profile').last);
    await tester.pumpAndSettle();

    Future<void> choose(String action) async {
      await tester.tap(find.byTooltip('Service options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    expect(find.text('Active'), findsOneWidget);
    await choose('Pause');
    expect(find.text('Paused'), findsOneWidget);
    await choose('Resume');
    expect(find.text('Active'), findsOneWidget);
    // Removing asks first.
    await choose('Remove');
    expect(find.text('Remove this service?'), findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(find.text('Active'), findsOneWidget);
  });
}
