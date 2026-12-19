import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/navigation/app_navigation.dart';
import 'package:influnza_app/core/theme/app_theme.dart';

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
}
