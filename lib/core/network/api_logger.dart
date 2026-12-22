import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_directory.dart';
import 'screen_tracker.dart';

/// Prints every API call to the terminal, ready to copy into Postman.
///
/// Requests are printed whole, tokens included, so they can be repeated as
/// they are. That is why this only ever runs in a debug build: [start]
/// returns null everywhere else, and the compiler drops the rest of this file
/// from profile and release apps. The production server is never logged.
///
/// The settings are in `lib/core/config/api_config.dart`.
abstract final class ApiLogger {
  /// Silences the log, for tests.
  static bool muted = false;

  /// Prints whole response bodies instead of a summary.
  static bool fullResponses = ApiConfig.showFullApiResponse;

  /// Prints one line per call instead of its headers, body and cURL.
  static bool short = ApiConfig.showShortApiLogs;

  /// Which screen is open, and how often it has called each API.
  static final screens = ScreenTracker(
    onEvent: (screen, event) {
      if (!enabled) return;
      debugPrint('');
      debugPrint('📱 $screen — $event');
    },
  );

  static int _count = 0;

  static bool get enabled =>
      kDebugMode &&
      ApiConfig.showApiLogs &&
      !muted &&
      ApiConfig.environment != AppEnvironment.production;

  /// Logs [request] and starts timing it. Null when logging is off.
  ///
  /// [fileName] marks a request whose body is a file, so its details are
  /// shown instead of its bytes.
  static ApiCallLog? start(http.BaseRequest request, {String? fileName}) {
    if (!kDebugMode) return null;
    if (!enabled) return null;
    final call = ApiCallLog._(++_count, request);
    _safely(() {
      final endpoint = _endpoint(request, fileName);
      final screen = screens.record(
        call.number,
        '${request.method} ${endpoint.path}',
        call._fingerprint,
      );
      if (short) {
        _printShort(call.number, request, endpoint, screen);
      } else {
        _print(_request(call.number, request, fileName, endpoint, screen));
      }
    });
    return call;
  }

  /// The log must never break the call it describes.
  static void _safely(VoidCallback log) {
    try {
      log();
    } catch (e) {
      debugPrint('API log failed: $e');
    }
  }

  // -------------------------------------------------------------- request

  /// The path as the API documents it, and what it is for.
  static ({String path, String? purpose}) _endpoint(
    http.BaseRequest request,
    String? fileName,
  ) {
    if (fileName != null) {
      return (path: '(file storage)', purpose: 'Upload the file itself');
    }
    final path = request.url.path;
    final at = path.indexOf('${ApiConfig.apiPath}/');
    return describeEndpoint(
      request.method,
      at < 0 ? path : path.substring(at + ApiConfig.apiPath.length),
    );
  }

  static String _duplicate(ScreenCall call) =>
      '⚠️ DUPLICATE of #${call.duplicateOf}, sent '
      '${_time(call.duplicateAfter!)} earlier'
      '${call.whileBuilding ? ' — sent while a widget was building' : ''}';

  static void _printShort(
    int number,
    http.BaseRequest request,
    ({String path, String? purpose}) endpoint,
    ScreenCall call,
  ) {
    debugPrint(
      '#$number ▶ ${request.method} ${endpoint.path}'
      ' · ${endpoint.purpose ?? 'purpose not listed'}'
      ' · ${call.screen} · ${call.here}× here, ${call.total}× total',
    );
    if (call.duplicateOf != null) debugPrint('   ${_duplicate(call)}');
  }

  static List<String> _request(
    int number,
    http.BaseRequest request,
    String? fileName,
    ({String path, String? purpose}) endpoint,
    ScreenCall call,
  ) {
    final token = _header(request.headers, 'authorization');
    final others = [
      for (final MapEntry(:key, :value) in request.headers.entries)
        if (key.toLowerCase() != 'authorization') '$key: $value',
    ];
    return [
      _top('API #$number ▶ ${request.method} ${endpoint.path}'),
      '│ Screen  : ${call.screen}'
          '${call.trigger == null ? '' : ' (${call.trigger})'}',
      '│ Purpose : ${endpoint.purpose ?? 'not listed in api_directory.dart'}',
      '│ Count   : ${call.here}× on this screen · ${call.total}× in total',
      if (call.duplicateOf != null) '│ ${_duplicate(call)}',
      '│ URL     : ${request.url}',
      '│ Token   : ${token ?? 'none'}',
      if (others.isEmpty) '│ Headers : none',
      for (final (i, header) in others.indexed)
        '│ ${i == 0 ? 'Headers :' : '         '} $header',
      ..._body(request, fileName),
      '└─ cURL (Postman → Import → paste):',
      curl(request, fileName: fileName),
    ];
  }

  static List<String> _body(http.BaseRequest request, String? fileName) {
    if (request is http.MultipartRequest) {
      return [
        '│ Upload  : multipart/form-data',
        for (final MapEntry(:key, :value) in request.fields.entries)
          '│ Field   : $key = $value',
        for (final file in request.files)
          '│ File    : field "${file.field}" · ${file.filename ?? 'no name'}'
              ' · ${file.contentType} · ${_size(file.length)}',
      ];
    }
    if (request is! http.Request) return const [];
    if (fileName != null) {
      final type = _header(request.headers, 'content-type') ?? 'unknown type';
      return [
        '│ Upload  : raw file body (no multipart fields)',
        '│ File    : $fileName · $type · ${_size(request.bodyBytes.length)}',
      ];
    }
    return ['│ Body    : ${request.bodyBytes.isEmpty ? 'none' : request.body}'];
  }

  /// [request] as one line that Postman or a terminal can run. A file is
  /// named, not included: run it from the folder the file is in.
  @visibleForTesting
  static String curl(http.BaseRequest request, {String? fileName}) {
    final parts = [
      'curl -X ${request.method} ${_quote('${request.url}')}',
      for (final MapEntry(:key, :value) in request.headers.entries)
        '-H ${_quote('$key: $value')}',
    ];
    if (request is http.MultipartRequest) {
      for (final MapEntry(:key, :value) in request.fields.entries) {
        parts.add('--form-string ${_quote('$key=$value')}');
      }
      for (final file in request.files) {
        parts.add(
          '-F ${_quote('${file.field}=@${file.filename ?? 'file'}'
          ';type=${file.contentType}')}',
        );
      }
    } else if (fileName != null) {
      parts.add('--data-binary ${_quote('@$fileName')}');
    } else if (request is http.Request && request.bodyBytes.isNotEmpty) {
      parts.add('--data-raw ${_quote(request.body)}');
    }
    return parts.join(' ');
  }

  static String _quote(String text) => "'${text.replaceAll("'", r"'\''")}'";

  // ------------------------------------------------------------- response

  static List<String> _response(
    ApiCallLog call,
    http.Response response,
    Duration time,
  ) {
    final failed = response.statusCode >= 400;
    final status = [
      '${response.statusCode}',
      if (response.reasonPhrase case final reason? when reason.isNotEmpty)
        reason,
    ].join(' ');
    return [
      _top(
        'API #${call.number} ${failed ? '✖' : '◀'} $status'
        ' · ${_time(time)} · ${_size(response.bodyBytes.length)}',
      ),
      '│ ${call._request.method} ${_place(call._request.url)}',
      if (failed) ..._error(response) else ..._result(response),
      _bottom,
    ];
  }

  /// Longest body that is short enough to print as it is.
  static const _shortBody = 500;

  /// Bodies over this are not even parsed, to keep the app quick.
  static const _parseLimit = 1024 * 1024;

  static List<String> _result(http.Response response) {
    if (response.bodyBytes.isEmpty) return ['│ Response: empty'];
    if (fullResponses) {
      final pretty = _pretty(_text(response));
      return ['│ Response:', for (final l in pretty.split('\n')) '│ $l'];
    }
    if (response.bodyBytes.length > _parseLimit) {
      return ['│ Summary : too large to summarise'];
    }
    final text = _text(response);
    if (text.length <= _shortBody) {
      return ['│ Response: ${_oneLine(text)}'];
    }
    return ['│ Summary : ${summary(text)}'];
  }

  /// The API's own words on what went wrong, from
  /// `{ "error": { "code", "message", "details"? } }`.
  static List<String> _error(http.Response response) {
    final text = _text(response);
    final body = _tryDecode(text);
    final error = body is Map ? body['error'] : null;
    if (error is! Map) return ['│ Error   : ${_cut(_oneLine(text), 1000)}'];
    return [
      '│ Error   : ${error['code'] ?? 'no code'} — '
          '${error['message'] ?? 'no message'}',
      if (error['details'] case final details?)
        '│ Details : ${_cut(jsonEncode(details), 2000)}',
    ];
  }

  /// The shape of a long body: its top-level fields, with lists and objects
  /// counted instead of printed.
  @visibleForTesting
  static String summary(String text) {
    final body = _tryDecode(text);
    if (body is Map) {
      const most = 12;
      final fields = [
        for (final MapEntry(:key, :value) in body.entries.take(most))
          '$key: ${_brief(value)}',
        if (body.length > most) '… ${body.length - most} more',
      ];
      return '{ ${fields.join(', ')} }';
    }
    if (body is List) return _brief(body);
    return _cut(_oneLine(text), 120);
  }

  static String _brief(Object? value) => switch (value) {
    List() => '[${value.length} items]',
    Map() => '{${value.length} fields}',
    String() => '"${_cut(value, 40)}"',
    _ => '$value',
  };

  // ------------------------------------------------------------- printing

  /// Android and iOS both cut a log line off after about 1000 bytes.
  static const _lineLimit = 950;

  static void _print(List<String> lines) {
    debugPrint('');
    for (final line in lines) {
      final parts = split(line, _lineLimit);
      if (parts.length == 1) {
        debugPrint(line);
        continue;
      }
      for (final (i, part) in parts.indexed) {
        debugPrint('[${i + 1}/${parts.length}] $part');
      }
      // The IDE's debug console and DevTools have no such limit, so a long
      // command can still be copied whole from there.
      if (line.startsWith('curl ')) developer.log(line, name: 'API cURL');
    }
  }

  /// Cuts [line] into parts of at most [limit] UTF-8 bytes, never inside a
  /// character.
  @visibleForTesting
  static List<String> split(String line, int limit) {
    // A character is at most three bytes per UTF-16 unit.
    if (line.length * 3 <= limit) return [line];
    final parts = <String>[];
    final part = StringBuffer();
    var bytes = 0;
    for (final rune in line.runes) {
      final size = rune < 0x80
          ? 1
          : rune < 0x800
          ? 2
          : rune < 0x10000
          ? 3
          : 4;
      if (bytes + size > limit) {
        parts.add('$part');
        part.clear();
        bytes = 0;
      }
      part.writeCharCode(rune);
      bytes += size;
    }
    return parts..add('$part');
  }

  static String _top(String title) =>
      '┌─ $title ${'─' * (50 - title.length).clamp(3, 50)}';

  static final _bottom = '└${'─' * 52}';

  // -------------------------------------------------------------- helpers

  static String? _header(Map<String, String> headers, String name) {
    for (final MapEntry(:key, :value) in headers.entries) {
      if (key.toLowerCase() == name) return value;
    }
    return null;
  }

  /// Where a call went, without its query, which the request already showed.
  static String _place(Uri url) => '${url.origin}${url.path}';

  static String _text(http.Response response) =>
      utf8.decode(response.bodyBytes, allowMalformed: true);

  static Object? _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  static String _pretty(String text) {
    final body = _tryDecode(text);
    return body == null
        ? text
        : const JsonEncoder.withIndent('  ').convert(body);
  }

  static String _oneLine(String text) =>
      text.trim().replaceAll(RegExp(r'\s*\n\s*'), ' ');

  static String _cut(String text, int most) =>
      text.length <= most ? text : '${text.substring(0, most)}…';

  static String _time(Duration time) => time.inMilliseconds < 1000
      ? '${time.inMilliseconds} ms'
      : '${(time.inMilliseconds / 1000).toStringAsFixed(1)} s';

  static String _size(int bytes) => bytes < 1024
      ? '$bytes B'
      : bytes < 1024 * 1024
      ? '${(bytes / 1024).toStringAsFixed(1)} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// One call being logged. Its number ties the answer to the request when
/// several run at once.
class ApiCallLog {
  ApiCallLog._(this.number, this._request);

  final int number;
  final http.BaseRequest _request;
  final _clock = Stopwatch()..start();

  /// Equal for calls that ask the API for exactly the same thing.
  late final _fingerprint = [
    _request.method,
    _request.url,
    // A file is told apart by its size: reading it all would be slow.
    if (_request case final http.Request r)
      r.bodyBytes.length > 64 * 1024 ? r.bodyBytes.length : r.body,
  ].join(' ');

  /// The API answered, with a success or an error status.
  void answered(http.Response response) {
    final time = (_clock..stop()).elapsed;
    ApiLogger._safely(() {
      ApiLogger.screens.ended(
        number,
        _fingerprint,
        failed: response.statusCode >= 400,
      );
      if (!ApiLogger.short) {
        ApiLogger._print(ApiLogger._response(this, response, time));
        return;
      }
      final failed = response.statusCode >= 400;
      debugPrint(
        '#$number ${failed ? '✖' : '◀'} ${response.statusCode}'
        ' · ${ApiLogger._time(time)}',
      );
      if (failed) ApiLogger._error(response).forEach(debugPrint);
    });
  }

  /// No answer came: [reason] is a short label, such as `TIMEOUT`.
  void failed(String reason, Object error) {
    final time = (_clock..stop()).elapsed;
    ApiLogger._safely(() {
      ApiLogger.screens.ended(number, _fingerprint, failed: true);
      if (ApiLogger.short) {
        debugPrint('#$number ✖ $reason · ${ApiLogger._time(time)} · $error');
        return;
      }
      ApiLogger._print([
        ApiLogger._top('API #$number ✖ $reason · ${ApiLogger._time(time)}'),
        '│ ${_request.method} ${ApiLogger._place(_request.url)}',
        '│ Error   : $error',
        ApiLogger._bottom,
      ]);
    });
  }
}
