import 'package:flutter/foundation.dart';

// =============================================================================
//  API BASE URL — पूरे ऐप का सर्वर पता सिर्फ़ इसी एक फ़ाइल में है
// =============================================================================
//
// सर्वर बदलना है? सिर्फ़ नीचे "STEP 1" में एक लाइन बदलें। कोई और फ़ाइल
// छूने की ज़रूरत नहीं — ऐप की हर API request यहीं से Base URL लेती है।
//
// ऐप चालू होते ही terminal में दिखेगा कि कौन सा environment और URL चल रहा है:
//
//   ┌─ INFLUNZA API ─────────────────────────────
//   │ Environment : DEVELOPMENT
//   │ Base URL    : https://influnza-api.onrender.com/api/v1
//   └────────────────────────────────────────────

/// ऐप किन-किन सर्वरों से बात कर सकता है।
enum AppEnvironment {
  /// अपने कंप्यूटर पर चल रहा API (backend developer के लिए)।
  local,

  /// Render पर hosted development सर्वर — रोज़ के काम के लिए।
  development,

  /// ऑफ़िस नेटवर्क का shared testing सर्वर — QA / testing के लिए।
  testing,

  /// Live सर्वर — Play Store / App Store वाली असली ऐप के लिए।
  production,
}

abstract final class ApiConfig {
  // ---------------------------------------------------------------------------
  // STEP 1: कौन सा environment चालू (ON) करना है
  // ---------------------------------------------------------------------------
  // जिसे चालू करना है, उसकी लाइन के आगे से // हटा दें।
  // बाकी सभी लाइनों के आगे // लगा दें (यानी वो बंद / OFF रहेंगी)।
  // ध्यान दें: एक समय पर सिर्फ़ एक ही लाइन चालू रहनी चाहिए, वरना ऐप build
  // नहीं होगा।

  // static const activeEnvironment = AppEnvironment.local;
  static const activeEnvironment = AppEnvironment.development; // ✅ चालू
  // static const activeEnvironment = AppEnvironment.testing;
  // static const activeEnvironment = AppEnvironment.production;

  // ---------------------------------------------------------------------------
  // STEP 2: हर environment का सर्वर पता (ज़रूरत हो तभी बदलें)
  // ---------------------------------------------------------------------------
  // सिर्फ़ सर्वर का पता लिखें — आख़िर में /api/v1 या / न लगाएँ,
  // वो ऐप ख़ुद जोड़ लेता है।

  // Local: अपने कंप्यूटर का API। Android emulator में localhost की जगह
  // 10.0.2.2 अपने-आप लग जाता है।
  static const String localUrl = 'http://localhost:4000';
  static const String localAndroidEmulatorUrl = 'http://10.0.2.2:4000';

  // Development: Render वाला सर्वर। (पहली request में ~30 सेकंड लग सकते हैं,
  // क्योंकि Render का सर्वर सो जाता है और जागने में समय लेता है।)
  static const String developmentUrl = 'https://influnza-api-3ofd.onrender.com';
  // static const String developmentUrl = 'https://influnza-api.onrender.com';

  // Testing: ऑफ़िस नेटवर्क का सर्वर। फ़ोन उसी Wi-Fi पर होना चाहिए।
  static const String testingUrl = 'http://192.168.1.44:4000';

  // Production: live सर्वर। अभी ख़ाली है — live सर्वर बनने पर यहाँ पता डालें।
  // ख़ाली रहते हुए production चालू किया तो ऐप शुरू होते ही error देगा।
  static const String productionUrl = '';

  // ---------------------------------------------------------------------------
  // STEP 3: Terminal में API logs
  // ---------------------------------------------------------------------------
  // हर API call का URL, headers, token, body और copy-ready cURL दिखता है।
  // ये logs सिर्फ़ Debug build में चलते हैं। Release build और production
  // सर्वर पर हमेशा बंद रहते हैं, चाहे नीचे कुछ भी लिखा हो।
  //
  // ⚠️ Logs में असली token दिखता है — terminal का screenshot या text किसी
  // बाहर वाले को न भेजें।

  // API logs चालू रखने हैं? बंद करने के लिए true की जगह false लिखें।
  static const bool showApiLogs = bool.fromEnvironment(
    'API_LOG',
    defaultValue: true,
  );

  // पूरा response छापना है? आमतौर पर false रखें — तब बड़े response का सिर्फ़
  // छोटा सारांश दिखता है। पूरा देखने के लिए true लिखें, या सिर्फ़ एक run के लिए:
  //   flutter run --dart-define=API_LOG_FULL=true
  static const bool showFullApiResponse = bool.fromEnvironment(
    'API_LOG_FULL',
    defaultValue: false,
  );

  // सिर्फ़ छोटे logs चाहिए? true करने पर हर API की बस एक लाइन दिखेगी: screen,
  // method, endpoint, उसका काम और गिनती — headers, body और cURL नहीं।
  // सिर्फ़ एक run के लिए:
  //   flutter run --dart-define=API_LOG_SHORT=true
  static const bool showShortApiLogs = bool.fromEnvironment(
    'API_LOG_SHORT',
    defaultValue: false,
  );

  // ---------------------------------------------------------------------------
  // बाकी settings (आमतौर पर बदलने की ज़रूरत नहीं)
  // ---------------------------------------------------------------------------

  /// हर API endpoint इसी path के नीचे है।
  static const apiPath = '/api/v1';

  /// एक request इतनी देर में पूरी न हो तो उसे fail माना जाता है।
  /// Render का सोया हुआ सर्वर जागने में ~30 सेकंड लेता है, इसलिए उससे ज़्यादा।
  static const timeout = Duration(seconds: 60);

  // ---------------------------------------------------------------------------
  // (Optional) बिना code बदले, सिर्फ़ एक run / build के लिए सर्वर बदलना:
  //
  //   flutter run --dart-define=APP_ENV=testing
  //   flutter build apk --dart-define=APP_ENV=production
  //   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4000/api/v1
  //
  // ये दिया हो तो STEP 1 वाली setting की जगह यही चलेगा।
  // ---------------------------------------------------------------------------
  static const _envFromBuild = String.fromEnvironment('APP_ENV');
  static const _urlFromBuild = String.fromEnvironment('API_BASE_URL');

  /// इस run में चल रहा environment।
  static AppEnvironment get environment {
    if (_envFromBuild.isEmpty) return activeEnvironment;
    for (final environment in AppEnvironment.values) {
      if (environment.name == _envFromBuild) return environment;
    }
    throw StateError(
      'Unknown APP_ENV "$_envFromBuild". Use one of: '
      '${AppEnvironment.values.map((e) => e.name).join(', ')}.',
    );
  }

  /// किसी environment का सर्वर पता, बिना /api/v1 और बिना आख़िरी / के।
  static String serverUrlFor(AppEnvironment environment) =>
      _trimSlash(switch (environment) {
        AppEnvironment.local =>
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? localAndroidEmulatorUrl
              : localUrl,
        AppEnvironment.development => developmentUrl,
        AppEnvironment.testing => testingUrl,
        AppEnvironment.production => productionUrl,
      });

  /// पूरा API पता, जैसे `https://influnza-api.onrender.com/api/v1`।
  /// ऐप की हर request यही पता इस्तेमाल करती है (`ApiClient`)।
  static String get baseUrl {
    if (_urlFromBuild.isNotEmpty) return _trimSlash(_urlFromBuild);
    final server = serverUrlFor(environment);
    if (server.isEmpty) {
      throw StateError(
        'No server address for the ${environment.name} environment. '
        'Set it in lib/core/config/api_config.dart (STEP 2).',
      );
    }
    return '$server$apiPath';
  }

  /// ऐप शुरू होते ही terminal में चालू environment और Base URL छापता है।
  static void logActive() {
    final name = _urlFromBuild.isNotEmpty
        ? 'CUSTOM (--dart-define=API_BASE_URL से)'
        : _envFromBuild.isNotEmpty
        ? '${environment.name.toUpperCase()} (--dart-define=APP_ENV से)'
        : environment.name.toUpperCase();
    debugPrint(
      '\n'
      '┌─ INFLUNZA API ─────────────────────────────\n'
      '│ Environment : $name\n'
      '│ Base URL    : $baseUrl\n'
      '└────────────────────────────────────────────',
    );
  }

  static String _trimSlash(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
