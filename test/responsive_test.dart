import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/responsive_pages.dart';

/// Every page and sheet, with the longest content, on every kind of screen.
void main() {
  for (final device in devices) {
    testWidgets('every page fits ${device.name}', (tester) async {
      final problems = <String>{};
      final report = FlutterError.onError;
      var current = '';
      FlutterError.onError = (details) {
        final lines = details.toString().split('\n');
        final where = lines.where((l) => l.contains('.dart:')).firstOrNull;
        problems.add(
          '$current: ${details.exceptionAsString().split('\n').first} '
          '${where?.trim() ?? ''}',
        );
      };
      try {
        device.apply(tester);
        for (final page in pages) {
          current = page.name;
          try {
            await openPage(tester, page, device);
            await _scrollThrough(tester);
          } on Object catch (e) {
            problems.add('$current: ${'$e'.split('\n').first}');
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 5));
        }
      } finally {
        FlutterError.onError = report;
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    }, variant: TargetPlatformVariant.only(device.platform));
  }
}

/// Builds every part of the page: lists only lay out what is near the screen.
Future<void> _scrollThrough(WidgetTester tester) async {
  final scrollables = [
    ...tester.stateList<ScrollableState>(
      find.byType(Scrollable).hitTestable(),
    ),
  ];
  for (final state in scrollables) {
    if (!state.mounted || axisDirectionToAxis(state.axisDirection) != Axis.vertical) {
      continue;
    }
    final position = state.position;
    while (state.mounted && position.pixels < position.maxScrollExtent) {
      position.jumpTo(
        (position.pixels + position.viewportDimension * 0.8).clamp(
          0,
          position.maxScrollExtent,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
    }
  }
}
