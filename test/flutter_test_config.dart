import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/network/api_logger.dart';
import 'package:influnza_app/core/theme/app_typography.dart';

/// Loads the app's font. The default test font draws every glyph as a full
/// square, which would report overflows that no device has.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  ApiLogger.muted = true; // Its own test turns it back on.
  final bytes = File(
    'assets/fonts/PlusJakartaSans-Variable.ttf',
  ).readAsBytesSync();
  final loader = FontLoader(AppTypography.fontFamily)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
  await testMain();
}
