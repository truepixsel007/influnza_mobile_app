import 'package:flutter/foundation.dart';

/// The servers the app can talk to: the one place their addresses live.
///
/// To switch server, change [AppEnvironment.selected] below. Or pick one for a
/// single run or build, without touching code:
///
/// ```bash
/// fvm flutter run --dart-define=APP_ENV=development
/// fvm flutter build apk --dart-define=APP_ENV=production
/// ```
///
/// To add a server, add a value here and give it an address in [serverUrl].
/// Nothing else in the app names a server: every request goes through
/// `ApiConfig.baseUrl`.
enum AppEnvironment {
  /// The API running on this computer.
  development,

  /// The shared test server on the office network.
  testing,

  /// The live server.
  production;

  /// ⭐ The environment the app uses unless `--dart-define=APP_ENV=…` says otherwise.
  static const AppEnvironment selected = AppEnvironment.testing;

  /// The live server's address, such as `https://api.example.com`.
  /// Empty until it exists; picking production before then stops the app at start.
  static const String _productionUrl = '';

  static const String _fromBuild = String.fromEnvironment('APP_ENV');

  /// The environment in use for this run.
  static AppEnvironment get current {
    if (_fromBuild.isEmpty) return selected;
    for (final environment in values) {
      if (environment.name == _fromBuild) return environment;
    }
    throw StateError(
      'Unknown APP_ENV "$_fromBuild". Use one of: '
      '${values.map((e) => e.name).join(', ')}.',
    );
  }

  /// The server's address, without the API path and without a trailing slash.
  String get serverUrl => switch (this) {
    // The Android emulator reaches this computer at 10.0.2.2, not localhost.
    development =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:4000'
          : 'http://localhost:4000',
    testing => 'http://192.168.1.44:4000',
    production => _productionUrl,
  };
}
