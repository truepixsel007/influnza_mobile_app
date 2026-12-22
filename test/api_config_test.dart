import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/config/api_config.dart';
import 'package:influnza_app/core/network/api_client.dart';

/// The server is chosen in one place, and every request uses it.
void main() {
  test('with no APP_ENV, the active environment is used', () {
    expect(ApiConfig.environment, ApiConfig.activeEnvironment);
  });

  test('development is the hosted server on Render', () {
    expect(
      ApiConfig.serverUrlFor(AppEnvironment.development),
      'https://influnza-api.onrender.com',
    );
  });

  test('the testing server is the one the team gave', () {
    expect(
      ApiConfig.serverUrlFor(AppEnvironment.testing),
      'http://192.168.1.44:4000',
    );
  });

  test('local is this computer, as the emulator sees it', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(
      ApiConfig.serverUrlFor(AppEnvironment.local),
      'http://10.0.2.2:4000',
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(
      ApiConfig.serverUrlFor(AppEnvironment.local),
      'http://localhost:4000',
    );
    debugDefaultTargetPlatformOverride = null;
  });

  test('every address is a server root, without the API path or a slash', () {
    for (final environment in AppEnvironment.values) {
      final url = ApiConfig.serverUrlFor(environment);
      if (url.isEmpty) continue; // production, until its address is set
      expect(Uri.parse(url).hasScheme, isTrue, reason: environment.name);
      expect(url.endsWith('/'), isFalse, reason: environment.name);
      expect(
        url.contains(ApiConfig.apiPath),
        isFalse,
        reason: environment.name,
      );
    }
  });

  test('the API client uses the active server', () {
    final url = '${ApiConfig.serverUrlFor(ApiConfig.activeEnvironment)}/api/v1';
    expect(ApiConfig.baseUrl, url);
    expect(ApiClient().baseUrl, url);
    expect(ApiClient().uri('/catalog').toString(), '$url/catalog');
  });

  test('the startup log names the environment and base URL', () {
    final lines = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
    try {
      ApiConfig.logActive();
    } finally {
      debugPrint = original;
    }
    final log = lines.join('\n');
    expect(log, contains(ApiConfig.activeEnvironment.name.toUpperCase()));
    expect(log, contains(ApiConfig.baseUrl));
  });
}
