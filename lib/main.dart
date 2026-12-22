import 'dart:async';
import 'dart:io' show Directory, File, FileMode; // TEMP perf probe
import 'dart:ui' show FlutterView;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/config/api_config.dart';
import 'core/theme/app_theme.dart';
import 'views/splash/splash_screen.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  _PerfLog.start(binding); // TEMP perf probe: remove after measuring.

  // Terminal में चालू API environment और Base URL दिखाएँ।
  ApiConfig.logActive();

  // The native launch screen is a copy of the splash screen's first frame and
  // stays up until Flutter draws that frame. Two things must be ready by then:
  //
  // * The system bars. The app sets the same style when it builds, but only
  //   after that frame, and on Android the embedding resets them on start.
  SystemChrome.setSystemUIOverlayStyle(AppTheme.lightOverlay);
  // * The logo, which otherwise decodes a few frames late. It is decoded for
  //   the screen's pixel ratio, which Android reports only after main starts.
  //   Waiting here is invisible: the launch screen already shows the logo.
  final view = await _measuredView(binding);
  await LogoBadge3D.precache(view?.devicePixelRatio ?? 1);

  runApp(const InflunzaApp());
}

/// The app's view once the platform has sent its size and pixel ratio.
Future<FlutterView?> _measuredView(WidgetsBinding binding) async {
  final view = binding.platformDispatcher.implicitView;
  if (view == null || !view.physicalSize.isEmpty) return view;
  final observer = _MetricsObserver();
  binding.addObserver(observer);
  try {
    await observer.changed.future.timeout(
      const Duration(milliseconds: 500),
      onTimeout: () {},
    );
  } finally {
    binding.removeObserver(observer);
  }
  return view;
}

class _MetricsObserver with WidgetsBindingObserver {
  final changed = Completer<void>();

  @override
  void didChangeMetrics() {
    if (!changed.isCompleted) changed.complete();
  }
}

// open ios/Runner.xcworkspace
// TEMP perf probe: remove after measuring. Prints frame timings to the
// device log, only in builds made with --dart-define=PERF_LOG=true.
class _PerfLog {
  static void start(WidgetsBinding binding) {
    if (!const bool.fromEnvironment('PERF_LOG')) return;
    final clock = Stopwatch()..start();
    final file = File('${Directory.systemTemp.path}/perf.txt')
      ..writeAsStringSync('');
    void print(String line) =>
        file.writeAsStringSync('$line\n', mode: FileMode.append);
    print('PERF main started');
    binding.waitUntilFirstFrameRasterized.then(
      (_) => print('PERF first frame on screen ${clock.elapsedMilliseconds}ms'),
    );
    binding.addTimingsCallback((timings) {
      for (final t in timings) {
        final build = t.buildDuration.inMicroseconds / 1000;
        final raster = t.rasterDuration.inMicroseconds / 1000;
        final total = t.totalSpan.inMicroseconds / 1000;
        if (total > 20) {
          print(
            'PERF slow frame at ${clock.elapsedMilliseconds}ms: '
            'build ${build.toStringAsFixed(1)}ms, '
            'raster ${raster.toStringAsFixed(1)}ms, '
            'total ${total.toStringAsFixed(1)}ms',
          );
        }
      }
    });
  }
}

// open ios/Runner.xcworkspace
