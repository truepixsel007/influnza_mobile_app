import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';
import 'package:influnza_app/widgets/app_nav_bar.dart';
import 'package:influnza_app/widgets/home_widgets.dart';

import 'support/fake_backend.dart';

void main() {
  /// Opens Edit profile from the creator's Profile tab.
  Future<void> openEditor(
    WidgetTester tester,
    FakeBackend backend, {
    Size size = const Size(390, 1800),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await tester.runAsync(() => signIn(backend, deps, 'creator'));
    await tester.pumpWidget(
      AppScope(
        dependencies: deps,
        child: MaterialApp(theme: AppTheme.light, home: const CreatorHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(AppNavBar), matching: find.text('Profile')),
    );
    await tester.pumpAndSettle();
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

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
  }

  testWidgets('sends only what changed, then shows the saved profile', (
    tester,
  ) async {
    final backend = FakeBackend();
    // As the live API may answer: a niche without its id.
    final creator = <String, dynamic>{
      ...profileJson()['creator'] as Map,
      'niches': [
        {'slug': 'food', 'name': 'Food'},
      ],
    };
    final saved = {...profileJson(), 'creator': creator};
    backend
      ..on('GET /creators/me', (_) => saved)
      ..on('PUT /creators/me', (request) {
        creator.addAll(backend.bodyOf(request));
        return saved;
      });
    await openEditor(tester, backend);

    await tester.enterText(find.widgetWithText(TextFormField, 'City'), 'Ludhiana');
    await save(tester);

    expect(backend.bodyOf(backend.calls('PUT /creators/me').single), {
      'city': 'Ludhiana',
    });
    expect(find.text('Save profile'), findsNothing);
    expect(find.text('Profile saved.'), findsOneWidget);
    expect(find.textContaining('Ludhiana'), findsOneWidget);
  });

  testWidgets('sends niches by their catalog id', (tester) async {
    final backend = FakeBackend()
      ..on('PUT /creators/me', (_) => profileJson());
    await openEditor(tester, backend);
    final others = find.descendant(
      of: find.byType(FilterChip),
      matching: find.text('Fashion'),
    );
    await tester.tap(others);
    await save(tester);
    expect(backend.bodyOf(backend.calls('PUT /creators/me').single), {
      'nicheIds': [niche('food', 'Food')['id'], niche('fashion', 'Fashion')['id']],
    });
  });

  testWidgets('saving without a change calls nothing', (tester) async {
    final backend = FakeBackend();
    await openEditor(tester, backend);
    await save(tester);
    expect(backend.calls('PUT /creators/me'), isEmpty);
    expect(find.text('Save profile'), findsNothing);
  });

  testWidgets('a refused save keeps the form open with the reason', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..on(
        'PUT /creators/me',
        (_) => Reply.error(400, 'VALIDATION', 'That city isn’t valid.'),
      );
    await openEditor(tester, backend);
    await tester.enterText(find.widgetWithText(TextFormField, 'City'), 'X');
    await save(tester);
    expect(find.text('That city isn’t valid.'), findsOneWidget);
    expect(find.text('Save profile'), findsOneWidget);
  });

  group('on a phone, saving goes to the first problem', () {
    const phone = Size(390, 700);

    FakeBackend backendWith(Map<String, dynamic> fields) {
      final profile = {
        ...profileJson(),
        'creator': {...profileJson()['creator'] as Map, ...fields},
      };
      return FakeBackend()
        ..on('GET /creators/me', (_) => profile)
        ..on('PUT /creators/me', (_) => profile);
    }

    /// Scrolls to the end, where the button is, and saves.
    Future<void> saveFromEnd(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Save profile'));
      await tester.pumpAndSettle();
      await save(tester);
    }

    /// [message] is on screen, above a keyboard [keyboard] high.
    void expectReadable(WidgetTester tester, String message, {double keyboard = 0}) {
      final rect = tester.getRect(find.text(message));
      expect(rect.top, greaterThan(0), reason: message);
      expect(rect.bottom, lessThan(phone.height - keyboard), reason: message);
      expect(find.text(message).hitTestable(), findsOneWidget);
    }

    bool isTyping(WidgetTester tester, String label) => tester
        .widget<EditableText>(find.descendant(
          of: find.widgetWithText(TextFormField, label),
          matching: find.byType(EditableText),
        ))
        .focusNode
        .hasFocus;

    testWidgets('one at a time, from the top', (tester) async {
      final backend = backendWith({
        'bio': '',
        'niches': <Object>[],
        'city': '',
        'state': null,
        'languages': <Object>[],
      });
      await openEditor(tester, backend, size: phone);

      const bio = 'Write at least 50 characters (0 so far).';
      expect(find.text(bio), findsNothing);
      await saveFromEnd(tester);
      expectReadable(tester, bio);
      expect(isTyping(tester, 'Bio'), isTrue);
      expect(tester.testTextInput.hasAnyClients, isTrue, reason: 'keyboard open');

      // The message goes as soon as the text is right.
      await tester.enterText(find.widgetWithText(TextFormField, 'Bio'), 'a' * 60);
      await tester.pumpAndSettle();
      expect(find.textContaining('Write at least'), findsNothing);

      await saveFromEnd(tester);
      expectReadable(tester, 'Pick at least one niche.');
      expect(isTyping(tester, 'Bio'), isFalse);
      await tester.tap(find.widgetWithText(FilterChip, 'Food'));
      await tester.pumpAndSettle();
      expect(find.text('Pick at least one niche.'), findsNothing);

      await saveFromEnd(tester);
      expectReadable(tester, 'Enter your city.');
      expect(isTyping(tester, 'City'), isTrue);
      expect(tester.testTextInput.hasAnyClients, isTrue, reason: 'keyboard open');
      await tester.enterText(find.widgetWithText(TextFormField, 'City'), 'Mohali');

      await saveFromEnd(tester);
      expectReadable(tester, 'Pick your state.');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Punjab').last);
      await tester.pumpAndSettle();

      await saveFromEnd(tester);
      expectReadable(tester, 'Pick at least one language.');
      await tester.tap(find.widgetWithText(FilterChip, 'Hindi'));
      expect(backend.calls('PUT /creators/me'), isEmpty);

      await saveFromEnd(tester);
      expect(backend.calls('PUT /creators/me'), hasLength(1));
      expect(find.text('Save profile'), findsNothing);
    });

    testWidgets('and keeps the message above the keyboard', (tester) async {
      await openEditor(tester, backendWith({'city': ''}), size: phone);
      await tester.ensureVisible(find.text('Save profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save profile'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expectReadable(tester, 'Enter your city.', keyboard: 320);
    });

    testWidgets('and stops a fourth niche, which the API refuses', (tester) async {
      final backend = backendWith({
        'niches': [
          niche('food', 'Food'),
          niche('fashion', 'Fashion'),
          niche('tech', 'Tech'),
        ],
      })
        ..on('GET /catalog', (_) => {
          ...catalogJson,
          'niches': [...catalogJson['niches']!, niche('travel', 'Travel')],
        });
      await openEditor(tester, backend, size: phone);
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'Travel'));
      await tester.tap(find.widgetWithText(FilterChip, 'Travel'));
      await saveFromEnd(tester);
      expectReadable(tester, 'Pick up to 3 niches. You have 4.');
      expect(backend.calls('PUT /creators/me'), isEmpty);
    });

    testWidgets('and a refusal by the API shows its reason', (tester) async {
      final backend = backendWith({})
        ..on('PUT /creators/me', (_) => const Reply(400, {
          'error': {
            'code': 'VALIDATION_ERROR',
            'message': 'The request contains invalid fields',
            'details': [
              {'path': 'languages', 'message': 'Pick up to 5 languages'},
            ],
          },
        }));
      await openEditor(tester, backend, size: phone);
      await tester.enterText(find.widgetWithText(TextFormField, 'City'), 'Delhi');
      await saveFromEnd(tester);
      expectReadable(tester, 'Pick up to 5 languages');
    });
  });
}
