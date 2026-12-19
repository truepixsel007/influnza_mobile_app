import 'app_environment.dart';

/// Where the Influenzaa API lives, read by every request the app makes.
///
/// The server comes from the selected [AppEnvironment]
/// (`lib/core/config/app_environment.dart`). One exact address can still be
/// forced for a single run, which wins over the environment:
///
/// ```bash
/// fvm flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4000/api/v1
/// ```
abstract final class ApiConfig {
  static const _fromBuild = String.fromEnvironment('API_BASE_URL');

  /// The path every endpoint sits under.
  static const apiPath = '/api/v1';

  /// The environment in use, for logs and debug screens.
  static AppEnvironment get environment => AppEnvironment.current;

  /// The full API address, without a trailing slash, such as
  /// `http://192.168.1.44:4000/api/v1`.
  static String get baseUrl {
    if (_fromBuild.isNotEmpty) return _trimSlash(_fromBuild);
    final server = _trimSlash(environment.serverUrl);
    if (server.isEmpty) {
      throw StateError(
        'No server address for the ${environment.name} environment. '
        'Set it in lib/core/config/app_environment.dart.',
      );
    }
    return '$server$apiPath';
  }

  /// How long one request may take before it is reported as failed.
  static const timeout = Duration(seconds: 25);

  static String _trimSlash(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
