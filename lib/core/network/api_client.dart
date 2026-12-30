import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../services/service_exception.dart';
import '../config/api_config.dart';
import 'api_logger.dart';
import 'json.dart';
import 'token_storage.dart';

/// A failed API call. [message] is the API's own message when it sent one,
/// so it can be shown to the user as is.
class ApiException extends ServiceException {
  const ApiException(
    super.message, {
    this.status,
    this.code,
    this.details,
  });

  /// The HTTP status, or null when the request never got an answer.
  final int? status;

  /// The API's error code, such as `CREATOR_NOT_LISTED`.
  final String? code;
  final Object? details;

  bool get isNetwork => status == null;
  bool get isUnauthorized => status == 401;
  bool get isForbidden => status == 403;
  bool get isNotFound => status == 404;
  bool get isConflict => status == 409;
}

/// Talks to the Influenzaa REST API.
///
/// Every call sends the access token as `Authorization: Bearer <token>`. The
/// API keeps the refresh token in the `inf_rt` cookie, which a browser stores
/// for itself; here the client reads it from `Set-Cookie`, keeps it in
/// [TokenStorage] and sends it back to `/auth/refresh` and `/auth/logout`.
///
/// When a call comes back 401 the client refreshes once and repeats it. Only
/// one refresh runs at a time, because the API revokes the whole session
/// when a rotated refresh token is used twice.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    TokenStorage? storage,
    String? baseUrl,
    this.timeout = ApiConfig.timeout,
  }) : _http = httpClient ?? http.Client(),
       _storage = storage ?? const SecureTokenStorage(),
       baseUrl = baseUrl ?? ApiConfig.baseUrl;

  static const refreshCookie = 'inf_rt';

  final http.Client _http;
  final TokenStorage _storage;
  final String baseUrl;
  final Duration timeout;

  String? _accessToken;
  String? _refreshToken;
  Future<bool>? _refreshing;

  /// Called once when the session ends on its own: the refresh token was
  /// rejected, so the user has to sign in again.
  VoidCallback? onSessionExpired;

  bool get hasSession => _accessToken != null || _refreshToken != null;

  /// Loads the refresh token saved by an earlier launch.
  Future<void> loadSavedSession() async {
    _refreshToken ??= await _storage.readRefreshToken();
  }

  /// Keeps the tokens from a sign-in or refresh response.
  Future<void> _keepTokens(Object? body, http.BaseResponse response) async {
    if (body is Map && body['accessToken'] is String) {
      _accessToken = body['accessToken'] as String;
    }
    final cookie = _readCookie(response.headers['set-cookie'], refreshCookie);
    if (cookie != null) {
      _refreshToken = cookie.isEmpty ? null : cookie;
      await _storage.writeRefreshToken(_refreshToken);
    }
  }

  /// Forgets the session on this device. Does not call the API.
  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    await _storage.writeRefreshToken(null);
  }

  /// The value of [name] in a `Set-Cookie` header: empty when the API cleared
  /// it, null when the header does not mention it.
  static String? _readCookie(String? header, String name) {
    if (header == null) return null;
    final match = RegExp('(?:^|[,;]\\s*)$name=([^;,]*)').firstMatch(
      header,
    );
    if (match == null) return null;
    final value = match.group(1)!.trim();
    final expired = RegExp(
      'Max-Age=0|Expires=Thu, 01 Jan 1970',
      caseSensitive: false,
    ).hasMatch(header);
    return expired ? '' : Uri.decodeComponent(value);
  }

  // ---------------------------------------------------------------- verbs

  Future<dynamic> get(
    String path, {
    Map<String, Object?>? query,
    bool auth = true,
  }) => send('GET', path, query: query, auth: auth);

  /// Like [get], with the value of the cookie the API set, for a page that
  /// has to send it back from a web view. Null when it set none.
  Future<(dynamic, String?)> getWithCookie(String path, String cookie) async {
    final response = await _sendChecked('GET', path);
    return (
      _decode(response),
      _readCookie(response.headers['set-cookie'], cookie),
    );
  }

  /// Where the API redirects a browser that opens [path] with [cookies]. The
  /// page itself is not opened. Null when the API does not redirect.
  Future<Uri?> redirectOf(
    String path, {
    Map<String, String> query = const {},
    Map<String, String> cookies = const {},
  }) async {
    final response = await _sendRaw(
      'GET',
      path,
      query: query,
      auth: false,
      cookies: cookies,
      followRedirects: false,
    );
    if (response.statusCode >= 400) throw _error(response, _decode(response));
    return Uri.tryParse(response.headers['location'] ?? '');
  }

  Future<dynamic> post(String path, {Object? body, bool auth = true}) =>
      send('POST', path, body: body, auth: auth);

  Future<dynamic> put(String path, {Object? body}) =>
      send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => send('DELETE', path);

  // ------------------------------------------------------------- sessions

  /// Calls an auth endpoint that starts or rotates a session, keeping the
  /// access token from the body and the refresh token from the cookie.
  Future<dynamic> postSession(String path, {Object? body}) async {
    final response = await _sendRaw(
      'POST',
      path,
      body: body,
      auth: false,
      withRefreshCookie: true,
    );
    final decoded = _decode(response);
    if (response.statusCode >= 400) throw _error(response, decoded);
    await _keepTokens(decoded, response);
    return decoded;
  }

  /// Gets a new access token with the saved refresh token. Returns false
  /// when there is no session to refresh or the API rejected it.
  Future<bool> refresh() => _refreshing ??= _refresh().whenComplete(
    () => _refreshing = null,
  );

  Future<bool> _refresh() async {
    await loadSavedSession();
    if (_refreshToken == null) return false;
    try {
      await postSession('/auth/refresh');
      return _accessToken != null;
    } on ApiException catch (e) {
      // Only a refused token ends the session. A lost connection, a rate
      // limit or a server fault keeps it for the next try.
      final refused = const {400, 401, 403}.contains(e.status);
      if (!refused) rethrow;
      await clearSession();
      return false;
    }
  }

  /// Ends the session on the API and on this device. Signing out always
  /// works on the device, even when the API cannot be reached.
  Future<void> logout() async {
    try {
      await loadSavedSession();
      if (_refreshToken != null) {
        await _sendRaw(
          'POST',
          '/auth/logout',
          auth: false,
          withRefreshCookie: true,
        );
      }
    } on Exception {
      // Nothing to do: the device forgets the session below.
    } finally {
      await clearSession();
    }
  }

  // ------------------------------------------------------------- transport

  Future<dynamic> send(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    bool auth = true,
  }) async => _decode(
    await _sendChecked(method, path, query: query, body: body, auth: auth),
  );

  /// Sends a request, refreshing the session once if needed. Throws an
  /// [ApiException] for an error answer.
  Future<http.Response> _sendChecked(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    bool auth = true,
  }) async {
    if (auth && _accessToken == null && _refreshToken != null) {
      if (!await refresh()) _endSession();
    }
    var response = await _sendRaw(
      method,
      path,
      query: query,
      body: body,
      auth: auth,
    );
    if (auth && response.statusCode == 401 && _refreshToken != null) {
      _accessToken = null;
      if (await refresh()) {
        response = await _sendRaw(
          method,
          path,
          query: query,
          body: body,
          auth: auth,
        );
      } else {
        _endSession();
      }
    }
    if (response.statusCode >= 400) throw _error(response, _decode(response));
    return response;
  }

  Never _endSession() {
    onSessionExpired?.call();
    throw const ApiException(
      'Your session has ended. Sign in again.',
      status: 401,
      code: 'SESSION_EXPIRED',
    );
  }

  Future<http.Response> _sendRaw(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    bool auth = true,
    bool withRefreshCookie = false,
    Map<String, String> cookies = const {},
    bool followRedirects = true,
  }) async {
    final request = http.Request(method, uri(path, query))
      ..followRedirects = followRedirects
      ..headers['Accept'] = 'application/json';
    final token = _accessToken;
    if (auth && token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    final sent = {
      ...cookies,
      if (withRefreshCookie) refreshCookie: ?_refreshToken,
    };
    if (sent.isNotEmpty) {
      request.headers['Cookie'] = [
        for (final MapEntry(:key, :value) in sent.entries)
          '$key=${Uri.encodeComponent(value)}',
      ].join('; ');
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      return await _exchange(request, timeout);
    } on TimeoutException {
      throw const ApiException(
        'The server is taking too long to answer. Try again.',
      );
    } on Exception {
      // A ClientException, or a failed TLS handshake, which http passes on
      // as it is.
      throw const ApiException(
        'Can’t reach Influenzaa. Check your connection and try again.',
      );
    }
  }

  /// Sends [request] and reads the whole answer, logging both in debug
  /// builds. Failures are logged and passed on as they are.
  Future<http.Response> _exchange(
    http.BaseRequest request,
    Duration timeout, {
    String? fileName,
  }) async {
    final log = ApiLogger.start(request, fileName: fileName);
    try {
      final streamed = await _http.send(request).timeout(timeout);
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(timeout);
      log?.answered(response);
      return response;
    } on TimeoutException {
      log?.failed('TIMEOUT', 'No answer within ${timeout.inSeconds} s');
      rethrow;
    } catch (e) {
      log?.failed('NO CONNECTION', e);
      rethrow;
    }
  }

  /// Uploads [bytes] straight to storage with a signed URL. The URL is used
  /// exactly as given and gets no access token. [fileName] is for the log.
  Future<void> upload(
    String url,
    List<int> bytes, {
    Map<String, String> headers = const {},
    String fileName = 'file',
  }) async {
    final request = http.Request('PUT', Uri.parse(url))
      ..headers.addAll(headers)
      ..bodyBytes = bytes;
    try {
      final response = await _exchange(
        request,
        const Duration(minutes: 10),
        fileName: fileName,
      );
      if (response.statusCode >= 300) {
        throw ApiException(
          'The file didn’t upload. Try again.',
          status: response.statusCode,
        );
      }
    } on TimeoutException {
      throw const ApiException('The upload took too long. Try again.');
    } on http.ClientException {
      throw const ApiException(
        'The upload stopped. Check your connection and try again.',
      );
    }
  }

  Uri uri(String path, [Map<String, Object?>? query]) {
    final params = <String, String>{
      for (final MapEntry(:key, :value) in (query ?? const {}).entries)
        if (value != null && '$value'.isNotEmpty) key: '$value',
    };
    final base = Uri.parse('$baseUrl$path');
    return params.isEmpty ? base : base.replace(queryParameters: params);
  }

  static Object? _decode(http.Response response) {
    if (response.body.isEmpty) return null;
    final type = response.headers['content-type'] ?? '';
    if (!type.contains('json')) return response.body;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return response.body;
    }
  }

  /// Reads `{ "error": { "code", "message", "details"? } }`.
  static ApiException _error(http.Response response, Object? body) {
    final status = response.statusCode;
    final error = body is Map ? objectOf(body, ['error']) : const <String, dynamic>{};
    final code = error.str(['code']);
    // With refused fields the message only says that some are invalid; the
    // details say which, in words meant for the user.
    final fields = {
      if (error['details'] case final List<dynamic> details)
        for (final detail in details)
          if (detail case {'message': final String message}) message,
    };
    final message = fields.isEmpty ? error.str(['message']) : fields.join('\n');
    return ApiException(
      message ?? _fallbackMessage(status),
      status: status,
      code: code,
      details: error['details'],
    );
  }

  static String _fallbackMessage(int status) => switch (status) {
    400 || 422 => 'Some details aren’t right. Check them and try again.',
    401 => 'Sign in to continue.',
    403 => 'You can’t do that with this account.',
    404 => 'That isn’t available any more.',
    409 => 'That changed in the meantime. Refresh and try again.',
    429 => 'Too many tries. Wait a minute and try again.',
    >= 500 => 'Something went wrong on our side. Try again shortly.',
    _ => 'That didn’t work. Try again.',
  };
}
