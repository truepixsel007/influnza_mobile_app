import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/navigation/app_navigation.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/widgets/motion.dart';

/// A home page with a button that opens a second page.
Future<void> _pumpTwoPages(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () =>
                  context.push<void>(const Scaffold(body: Text('Second'))),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  expect(find.text('Second'), findsOneWidget);
}

/// Sends one of Android's predictive back messages, as the engine does.
Future<void> _backGesture(
  WidgetTester tester,
  String method, [
  double progress = 0,
]) async {
  const codec = StandardMethodCodec();
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.backGesture.name,
    codec.encodeMethodCall(
      MethodCall(method, <String, dynamic>{
        'touchOffset': <double>[5, 300],
        'progress': progress,
        'swipeEdge': 0,
      }),
    ),
    (_) {},
  );
}

void main() {
  testWidgets(
    'a swipe from the left edge goes back on every platform',
    (tester) async {
      await _pumpTwoPages(tester);
      await tester.dragFrom(const Offset(4, 300), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    },
    variant: TargetPlatformVariant.mobile(),
  );

  testWidgets(
    'Android back gesture drags the page, then goes back',
    (tester) async {
      await _pumpTwoPages(tester);

      await _backGesture(tester, 'startBackGesture');
      await _backGesture(tester, 'updateBackGestureProgress', 0.5);
      await tester.pump();
      // Halfway: the page has moved right and the home page shows behind it.
      expect(tester.getTopLeft(find.text('Second')).dx, greaterThan(100));
      expect(find.text('Open'), findsOneWidget);

      await _backGesture(tester, 'commitBackGesture');
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'a cancelled Android back gesture stays on the page',
    (tester) async {
      await _pumpTwoPages(tester);

      await _backGesture(tester, 'startBackGesture');
      await _backGesture(tester, 'updateBackGestureProgress', 0.3);
      await tester.pump();
      await _backGesture(tester, 'cancelBackGesture');
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Second')).dx, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'letting go of an Android back gesture never reopens the page',
    (tester) async {
      await _pumpTwoPages(tester);
      await _backGesture(tester, 'startBackGesture');
      await _backGesture(tester, 'updateBackGestureProgress', 0.5);
      await tester.pump();
      var last = tester.getTopLeft(find.text('Second')).dx;
      await _backGesture(tester, 'commitBackGesture');
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (find.text('Second').evaluate().isEmpty) break;
        final now = tester.getTopLeft(find.text('Second')).dx;
        expect(now, greaterThanOrEqualTo(last));
        last = now;
      }
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsNothing);
      // The gesture is over: the home page answers taps again.
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'on Android both pages slide as pictures, and are live at rest',
    (tester) async {
      await _pumpTwoPages(tester);
      List<bool> pictures() => [
        for (final snapshot in tester.widgetList<SnapshotWidget>(
          find.byType(SnapshotWidget, skipOffstage: false),
        ))
          snapshot.controller.allowSnapshotting,
      ];
      expect(pictures(), [false, false]);
      Navigator.of(tester.element(find.text('Second'))).pop();
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(pictures(), [true, true]);
      await tester.pumpAndSettle();
      expect(pictures(), [false]);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'a list that enters piece by piece is complete in the picture',
    (tester) async {
      late BuildContext home;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) {
              home = context;
              return const Scaffold();
            },
          ),
        ),
      );
      home.push<void>(
        const Scaffold(body: EntranceList(children: [Text('Row')])),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('Row', skipOffstage: false),
              matching: find.byType(FadeTransition, skipOffstage: false),
            )
            .first,
      );
      expect(fade.opacity.value, 1);
      await tester.pumpAndSettle();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
