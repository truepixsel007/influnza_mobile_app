import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/widgets/app_nav_bar.dart';
import 'package:influnza_app/widgets/home_widgets.dart';

import 'support/fake_backend.dart';

void main() {
  /// Opens the Profile tab as a brand, or as a guest.
  Future<AppDependencies> openProfile(
    WidgetTester tester,
    FakeBackend backend, {
    bool signedIn = true,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    if (signedIn) await tester.runAsync(() => signIn(backend, deps, 'buyer'));
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.light, home: const BuyerHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(AppNavBar), matching: find.text('Profile')),
    );
    await tester.pumpAndSettle();
    return deps;
  }

  Future<void> openEditor(WidgetTester tester) async {
    // Only the pencil on the profile card opens it, not a menu row as well.
    expect(find.text('Edit profile'), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(ProfileCard),
        matching: find.byTooltip('Edit profile'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save profile'), findsOneWidget);
  }

  Future<void> save(WidgetTester tester, [String? name]) async {
    if (name != null) await tester.enterText(find.byType(TextFormField), name);
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
  }

  testWidgets('a brand changes its name and sees it on the profile', (
    tester,
  ) async {
    final backend = FakeBackend();
    var user = userJson('buyer');
    backend
      ..on('GET /auth/me', (_) => {'user': user})
      ..on('PUT /auth/me', (request) {
        user = {...user, ...backend.bodyOf(request)};
        return {'user': user};
      });
    final deps = await openProfile(tester, backend);
    await openEditor(tester);
    expect(find.widgetWithText(TextFormField, 'Chai Co'), findsOneWidget);
    await save(tester, ' Chai & Co ');

    expect(backend.bodyOf(backend.calls('PUT /auth/me').single), {
      'name': 'Chai & Co',
    });
    expect(find.text('Save profile'), findsNothing);
    expect(find.text('Profile saved.'), findsOneWidget);
    expect(find.text('Chai & Co'), findsOneWidget);
    expect(deps.session.user?.name, 'Chai & Co');
  });

  testWidgets('saving without a change calls nothing', (tester) async {
    final backend = FakeBackend();
    await openProfile(tester, backend);
    await openEditor(tester);
    await save(tester);
    expect(backend.calls('PUT /auth/me'), isEmpty);
    expect(find.text('Save profile'), findsNothing);
  });

  testWidgets('an empty name is not sent', (tester) async {
    final backend = FakeBackend();
    await openProfile(tester, backend);
    await openEditor(tester);
    await save(tester, ' ');
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(backend.calls('PUT /auth/me'), isEmpty);
  });

  testWidgets('without the API route, says so and keeps the old name', (
    tester,
  ) async {
    final backend = FakeBackend();
    final deps = await openProfile(tester, backend);
    await openEditor(tester);
    await save(tester, 'Chai & Co');
    expect(find.textContaining('isn’t available yet'), findsOneWidget);
    expect(find.text('Save profile'), findsOneWidget);
    expect(find.text('Profile saved.'), findsNothing);
    expect(deps.session.user?.name, 'Chai Co');
  });

  testWidgets('a guest has no profile to edit', (tester) async {
    await openProfile(tester, FakeBackend(), signedIn: false);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byTooltip('Edit profile'), findsNothing);
    expect(find.text('Edit profile'), findsNothing);
  });
}
