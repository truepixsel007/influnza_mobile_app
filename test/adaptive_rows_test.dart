import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/widgets/adaptive_rows.dart';

void main() {
  Future<void> pump(WidgetTester tester, double width, Widget row) =>
      tester.pumpWidget(
        MaterialApp(
          home: Center(
            // Cards of equal height measure their rows before laying them out.
            child: SizedBox(
              width: width,
              child: IntrinsicHeight(child: row),
            ),
          ),
        ),
      );

  Widget box(String key, double width) =>
      SizedBox(key: Key(key), width: width, height: 20);

  Rect rect(WidgetTester tester, String key) =>
      tester.getRect(find.byKey(Key(key)));

  testWidgets('a trailing part drops below text it would squeeze', (
    tester,
  ) async {
    Widget row() =>
        TrailingRow(trailing: box('end', 100), child: box('text', 300));
    await pump(tester, 300, row());
    expect(rect(tester, 'end').top, rect(tester, 'text').top);
    expect(rect(tester, 'text').width, 192);

    await pump(tester, 200, row());
    expect(rect(tester, 'end').top, greaterThan(rect(tester, 'text').bottom));
    expect(rect(tester, 'text').width, 200);
  });

  testWidgets('equal columns break into lines when one does not fit', (
    tester,
  ) async {
    Widget row() => EqualRow(
      buttons: true,
      children: [box('a', 90), box('b', 90), box('c', 90)],
    );
    await pump(tester, 324, row());
    expect(rect(tester, 'a').top, rect(tester, 'c').top);
    expect(rect(tester, 'a').width, 100);

    await pump(tester, 212, row());
    expect(rect(tester, 'a').top, rect(tester, 'b').top);
    expect(rect(tester, 'c').top, greaterThan(rect(tester, 'a').bottom));
    expect(rect(tester, 'c').width, 212);
  });
}
