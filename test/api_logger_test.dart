import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:influnza_app/core/network/api_client.dart';
import 'package:influnza_app/core/network/api_logger.dart';
import 'package:influnza_app/core/network/token_storage.dart';

class _NoStorage implements TokenStorage {
  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> writeRefreshToken(String? token) async {}
}

void main() {
  late List<String> lines;
  final original = debugPrint;

  setUp(() {
    lines = [];
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    ApiLogger.muted = false;
  });
  tearDown(() {
    debugPrint = original;
    ApiLogger.muted = true;
    ApiLogger.fullResponses = false;
  });

  ApiClient client(
    FutureOr<http.Response> Function(http.Request) answer, {
    Duration timeout = const Duration(seconds: 5),
  }) => ApiClient(
    httpClient: MockClient((request) async => answer(request)),
    storage: _NoStorage(),
    baseUrl: 'https://api.test/api/v1',
    timeout: timeout,
  );

  http.Response json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  String log() => lines.join('\n');
  String curl() => lines.singleWhere((line) => line.startsWith('curl '));

  test('a request shows everything Postman needs, token included', () async {
    final api = client(
      (request) => request.url.path.endsWith('/login')
          ? json({'accessToken': 'secret.token.value'})
          : json({'ok': true}),
    );
    await api.postSession('/auth/login');
    lines.clear();
    await api.patch('/me', body: {'bio': "it's me"});

    expect(log(), contains('▶ PATCH'));
    expect(log(), contains('URL     : https://api.test/api/v1/me'));
    expect(log(), contains('Token   : Bearer secret.token.value'));
    expect(log(), contains('Content-Type: application/json'));
    expect(log(), contains('Body    : {"bio":"it\'s me"}'));
    expect(curl(), startsWith("curl -X PATCH 'https://api.test/api/v1/me'"));
    expect(curl(), contains("-H 'Authorization: Bearer secret.token.value'"));
    expect(curl(), endsWith(r"""--data-raw '{"bio":"it'\''s me"}'"""));
    expect(log(), contains('◀ 200'));
    expect(log(), contains('Response: {"ok":true}'));
  });

  test('a long response is summed up, unless the whole is asked for', () async {
    final api = client(
      (_) => json({
        'items': [
          for (var i = 0; i < 50; i++) {'name': 'creator number $i'},
        ],
        'total': 50,
      }),
    );
    await api.get('/creators', query: {'city': 'New Delhi'});
    expect(log(), contains('Summary : { items: [50 items], total: 50 }'));
    expect(log(), isNot(contains('creator number')));
    expect(log(), contains('creators?city=New+Delhi'));

    ApiLogger.fullResponses = true;
    await api.get('/creators');
    expect(log(), contains('creator number 49'));
  });

  test('API errors, timeouts and lost connections are named', () async {
    await expectLater(
      client(
        (_) => json({
          'error': {
            'code': 'VALIDATION',
            'message': 'Bad city',
            'details': ['city'],
          },
        }, 422),
      ).get('/creators'),
      throwsA(isA<ApiException>()),
    );
    expect(log(), contains('✖ 422'));
    expect(log(), contains('Error   : VALIDATION — Bad city'));
    expect(log(), contains('Details : ["city"]'));

    await expectLater(
      client(
        (_) => Completer<http.Response>().future,
        timeout: const Duration(milliseconds: 10),
      ).get('/slow'),
      throwsA(isA<ApiException>()),
    );
    expect(log(), contains('✖ TIMEOUT'));

    await expectLater(
      client((_) => throw http.ClientException('refused')).get('/off'),
      throwsA(isA<ApiException>()),
    );
    expect(log(), contains('✖ NO CONNECTION'));
    expect(log(), contains('refused'));
  });

  test('an upload shows the file, not its bytes', () async {
    await client((_) => http.Response('', 200)).upload(
      'https://storage.test/draft?signature=abc',
      utf8.encode('x' * 2048),
      headers: {'Content-Type': 'video/mp4'},
      fileName: 'reel.mp4',
    );
    expect(log(), contains('▶ PUT'));
    expect(log(), contains('File    : reel.mp4 · video/mp4 · 2.0 KB'));
    expect(log(), contains('Token   : none'));
    expect(log(), isNot(contains('xxxx')));
    expect(curl(), endsWith("--data-binary '@reel.mp4'"));
  });

  test('a multipart upload shows its field names', () {
    final request =
        http.MultipartRequest('POST', Uri.parse('https://api.test/files'))
          ..fields['kind'] = 'avatar'
          ..files.add(
            http.MultipartFile.fromBytes('photo', [1, 2], filename: 'me.png'),
          );
    ApiLogger.start(request);
    expect(log(), contains('Field   : kind = avatar'));
    expect(log(), contains('File    : field "photo" · me.png'));
    expect(curl(), contains("--form-string 'kind=avatar'"));
    expect(curl(), contains("-F 'photo=@me.png;type="));
  });

  test('a line too long for the phone log is split without loss', () async {
    final note = '₹ हिंदी ' * 300;
    await client((_) => json({})).post('/notes', body: {'note': note});
    for (final line in lines) {
      expect(utf8.encode(line).length, lessThan(1000));
    }
    final part = RegExp(r'^\[\d+/\d+\] ');
    final joined = lines
        .where(part.hasMatch)
        .map((line) => line.replaceFirst(part, ''))
        .join();
    expect(joined, contains('--data-raw \'{"note":"$note"}\''));
  });

  test('nothing is printed when muted', () async {
    ApiLogger.muted = true;
    await client((_) => json({})).get('/creators');
    expect(lines, isEmpty);
  });
}
