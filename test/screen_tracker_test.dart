import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:influnza_app/core/navigation/app_navigation.dart';
import 'package:influnza_app/core/network/api_directory.dart';
import 'package:influnza_app/core/network/api_logger.dart';
import 'package:influnza_app/core/network/screen_tracker.dart';

/// Stands in for a service call. Answers with [status], or never when null.
void _call(String method, String path, {int? status = 200}) {
  final request = http.Request(method, Uri.parse('https://x.test/api/v1$path'));
  final log = ApiLogger.start(request);
  if (status != null) log?.answered(http.Response('{}', status));
}

class ListScreen extends StatelessWidget {
  const ListScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold();
}

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  @override
  void initState() {
    super.initState();
    _call('GET', '/orders/7');
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

/// Calls the API from build, as no screen should.
class CarelessScreen extends StatefulWidget {
  const CarelessScreen({super.key});

  @override
  State<CarelessScreen> createState() => _CarelessScreenState();
}

class _CarelessScreenState extends State<CarelessScreen> {
  @override
  Widget build(BuildContext context) {
    _call('GET', '/cart');
    return Scaffold(
      body: TextButton(
        onPressed: () => setState(() {}),
        child: const Text('rebuild'),
      ),
    );
  }
}

void main() {
  late List<String> lines;
  final original = debugPrint;
  String log() => lines.join('\n');

  /// Runs [body] with the log captured. The test framework wants debugPrint
  /// back before the test ends.
  Future<void> logged(Future<void> Function() body) async {
    lines = [];
    ApiLogger.screens.reset();
    ApiLogger.muted = false;
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    try {
      await body();
    } finally {
      debugPrint = original;
      ApiLogger.muted = true;
      ApiLogger.short = false;
      ApiLogger.screens.reset();
    }
  }

  Future<BuildContext> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [
          ScreenObserver(ApiLogger.screens, home: 'ListScreen'),
        ],
        home: const ListScreen(),
      ),
    );
    return tester.element(find.byType(ListScreen));
  }

  testWidgets('a call names its screen, purpose and count', (tester) async {
    await logged(() async {
      final context = await pumpApp(tester);
      expect(log(), contains('📱 ListScreen — opened'));

      context.push<void>(const DetailScreen());
      await tester.pumpAndSettle();
      expect(log(), contains('📱 DetailScreen — opened'));
      expect(log(), contains('▶ GET /orders/:id'));
      expect(log(), contains('Screen  : DetailScreen (opened)'));
      expect(log(), contains('Purpose : Load one order'));
      expect(log(), contains('1× on this screen · 1× in total'));

      // Opened again: a new visit, and no duplicate.
      Navigator.of(tester.element(find.byType(DetailScreen))).pop();
      await tester.pumpAndSettle();
      expect(log(), contains('📱 ListScreen — came back'));
      context.push<void>(const DetailScreen());
      await tester.pumpAndSettle();
      expect(log(), contains('1× on this screen · 2× in total'));
      expect(log(), isNot(contains('DUPLICATE')));
    });
  });

  testWidgets('a call repeated by a rebuild is a duplicate', (tester) async {
    await logged(() async {
      final context = await pumpApp(tester);
      context.push<void>(const CarelessScreen());
      await tester.pumpAndSettle();
      expect(log(), isNot(contains('DUPLICATE')));
      await tester.tap(find.text('rebuild'));
      await tester.pumpAndSettle();
      expect(log(), contains('⚠️ DUPLICATE of #'));
      expect(log(), contains('sent while a widget was building'));
      expect(log(), contains('2× on this screen'));
    });
  });

  testWidgets('loading again for a reason is not a duplicate', (tester) async {
    await logged(() async {
      await pumpApp(tester);
      final screens = ApiLogger.screens;

      _call('GET', '/cart');
      await screens.onRefresh(() async => _call('GET', '/cart'))();
      expect(log(), contains('📱 ListScreen — pulled to refresh'));
      _call('POST', '/cart/items');
      _call('GET', '/cart');
      screens.tab('cart');
      expect(log(), contains('📱 ListScreen › cart — tab opened'));
      _call('GET', '/cart', status: 401);
      _call('GET', '/cart');
      _call('GET', '/orders?page=1');
      _call('GET', '/orders?page=2');
      expect(log(), isNot(contains('DUPLICATE')));

      _call('GET', '/orders?page=2');
      expect(log(), contains('DUPLICATE'));
    });
  });

  testWidgets('short logs take one line per call', (tester) async {
    await logged(() async {
      await pumpApp(tester);
      lines.clear();
      ApiLogger.short = true;
      _call('GET', '/cart');
      expect(lines, hasLength(2));
      expect(
        lines.first,
        endsWith(
          '▶ GET /cart · Load the cart · ListScreen · 1× here, 1× total',
        ),
      );
      expect(lines.last, contains('◀ 200'));
    });
  });

  test('an id is not mistaken for a named endpoint', () {
    expect(describeEndpoint('GET', '/orders/abc').path, '/orders/:id');
    expect(describeEndpoint('GET', '/campaigns/mine').path, '/campaigns/mine');
    expect(describeEndpoint('GET', '/unknown/1').purpose, isNull);
  });

  test('every endpoint the services call has a purpose', () {
    final call = RegExp(
      r"_api\s*\.(get|post|put|patch|delete|postSession)\(\s*'([^']+)'",
    );
    final action = RegExp(r"_act\(id, '([^']+)'");
    var found = 0;
    void check(String method, String path) {
      found++;
      expect(
        describeEndpoint(method, path).purpose,
        isNotNull,
        reason: 'Add "$method $path" to api_directory.dart',
      );
    }

    for (final file in Directory('lib/services').listSync().whereType<File>()) {
      final source = file.readAsStringSync();
      for (final match in call.allMatches(source)) {
        // The order actions are checked one by one below.
        if (match[2]!.endsWith(r'/$action')) continue;
        final verb = match[1]! == 'postSession' ? 'POST' : match[1]!;
        check(verb.toUpperCase(), match[2]!.replaceAll(RegExp(r'\$\w+'), 'x1'));
      }
      for (final match in action.allMatches(source)) {
        check('POST', '/orders/x1/${match[1]}');
      }
    }
    expect(found, greaterThan(55));
  });
}
