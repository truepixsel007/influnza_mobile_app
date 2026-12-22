// Renders the native launch screen images from the Flutter splash screen, so
// the screen shown by Android and iOS before Flutter starts is the splash
// screen's first frame.
//
// Run it again whenever the splash screen's background or opening pose of the
// logo changes:
//
//   flutter test tool/launch_screen/generate_launch_assets_test.dart
//
// It writes:
//   * the logo as it looks on the first frame, for Android (every density)
//     and iOS (@1x, @2x, @3x);
//   * the page gradient and the three glows of AppBackground, for iOS. Android
//     draws these with shapes in res/drawable/splash_background.xml;
//   * the logo's offset from the centre of the safe area, printed below. It
//     has to match LaunchScreen.storyboard and launch_background.xml.
//
// It fails if the logo drawn here no longer matches the real splash screen.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/theme/app_colors.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/core/theme/app_typography.dart';
import 'package:influnza_app/views/splash/splash_screen.dart';
import 'package:influnza_app/widgets/app_background.dart';

const _android = 'android/app/src/main/res';
const _ios = 'ios/Runner/Assets.xcassets';

/// Size of the box around the logo in SplashScreen._buildLogo.
const _logoBox = Size(310, 300);

/// The logo on the splash screen's first frame, when both animation
/// controllers are at zero. Mirrors SplashScreen._buildLogo: the intro starts
/// the logo at 60% scale, turned away; the satellites are fully transparent.
Widget _firstFrameLogo() => SizedBox.fromSize(
  size: _logoBox,
  child: Center(
    child: Transform.scale(
      scale: 0.6,
      child: const LogoBadge3D(
        // -1.0 * (1 - 0) - 0.34 + 0.14 * cos(0)
        rotationY: -1.2,
        // 0.4 * (1 - 0) + 0.14 + 0.05 * sin(0)
        rotationX: 0.54,
        shine: 0,
      ),
    ),
  ),
);

/// AppBackground's glows: size and colour, in the order it paints them.
const _glows = {
  'LaunchGlowTopRight': (340.0, Color(0x668B5CF6)),
  'LaunchGlowLeft': (320.0, Color(0x59F9A8D4)),
  'LaunchGlowBottomRight': (340.0, Color(0x4DC4A7FF)),
};

Widget _glow(double size, Color color) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
  ),
);

void main() {
  setUpAll(() async {
    final bytes = File(
      'assets/fonts/PlusJakartaSans-Variable.ttf',
    ).readAsBytesSync();
    await (FontLoader(
      AppTypography.fontFamily,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  testWidgets('generate launch screen assets', (tester) async {
    // Tests draw shadows without blur by default; the device blurs them.
    debugDisableShadows = false;
    try {
      await _generate(tester);
    } finally {
      debugDisableShadows = true;
    }
  });
}

Future<void> _generate(WidgetTester tester) async {
  const screen = Size(390, 844);
  final key = GlobalKey();

  // 1. The real splash screen's first frame, and where its logo sits.
  final real = await _render(
    tester,
    key,
    screen,
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(transitionDuration: Duration(days: 1)),
    ),
  );
  final logoCentre = tester.getCenter(find.byType(LogoBadge3D));
  final offset = logoCentre - screen.center(Offset.zero);
  expect(offset.dx, 0);

  // 2. The same frame built from the pieces the native screens use.
  final composite = await _render(
    tester,
    key,
    screen,
    Directionality(
      textDirection: TextDirection.ltr,
      child: AppBackground(
        plain: true,
        child: Center(
          child: Transform.translate(offset: offset, child: _firstFrameLogo()),
        ),
      ),
    ),
  );
  final difference = await _maxDifference(tester, real, composite);
  expect(
    difference,
    lessThanOrEqualTo(2),
    reason:
        'The first frame of SplashScreen changed. Update _firstFrameLogo '
        'to match it.',
  );

  // 3. The images.
  const androidDensities = {
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };
  for (final MapEntry(key: bucket, value: ratio) in androidDensities.entries) {
    final png = await _png(tester, key, _logoBox, ratio, _firstFrameLogo());
    _write('$_android/drawable-$bucket/launch_logo.png', png);
  }

  final iosImages = <String, Map<int, Uint8List>>{
    'LaunchLogo': {
      for (final scale in [1, 2, 3])
        scale: await _png(
          tester,
          key,
          _logoBox,
          scale.toDouble(),
          _firstFrameLogo(),
        ),
    },
    // Soft gradients with no edges: iOS scales @1x up with no visible loss,
    // and @3x copies would add almost 2 MB.
    for (final MapEntry(key: name, value: (size, color)) in _glows.entries)
      name: {
        1: await _png(tester, key, Size.square(size), 1, _glow(size, color)),
      },
  };
  // UIImageView stretches this to the screen. The gradient is vertical and
  // linear, so stretching it changes nothing.
  iosImages['LaunchBackground'] = {
    1: await _png(
      tester,
      key,
      const Size(8, 512),
      1,
      DecoratedBox(
        decoration: BoxDecoration(gradient: AppPalette.light.pageGradient),
      ),
    ),
  };
  for (final MapEntry(key: name, value: scales) in iosImages.entries) {
    _writeImageSet(name, scales);
  }

  // The colour Android 12+ fills its system splash with: the average of
  // the page, so the fade into the first frame barely shows.
  final average = await _average(tester, composite);

  // ignore: avoid_print
  print(
    'Logo centre: ${offset.dy} from the centre of the safe area.\n'
    'Average background colour: $average\n'
    'Largest channel difference from the real splash: $difference',
  );
}

Future<ui.Image> _render(
  WidgetTester tester,
  GlobalKey key,
  Size size,
  Widget child, {
  double ratio = 1,
}) async {
  tester.view
    ..physicalSize = size * ratio
    ..devicePixelRatio = ratio
    ..padding = FakeViewPadding.zero
    ..viewPadding = FakeViewPadding.zero;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(RepaintBoundary(key: key, child: child));
  // Images decode outside the fake clock; wait for them, then draw again.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = (element.widget as Image).image;
      await precacheImage(image, element);
    }
  });
  await tester.pump();

  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await tester.runAsync(
    () => boundary.toImage(pixelRatio: ratio),
  );
  return image!;
}

Future<Uint8List> _png(
  WidgetTester tester,
  GlobalKey key,
  Size size,
  double ratio,
  Widget child,
) async {
  final image = await _render(
    tester,
    key,
    size,
    MediaQuery(
      data: MediaQueryData(size: size, devicePixelRatio: ratio),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: child),
      ),
    ),
    ratio: ratio,
  );
  final data = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.png),
  );
  return data!.buffer.asUint8List();
}

Future<Uint8List> _rgba(WidgetTester tester, ui.Image image) async =>
    (await tester.runAsync(image.toByteData))!.buffer.asUint8List();

Future<int> _maxDifference(WidgetTester tester, ui.Image a, ui.Image b) async {
  final pa = await _rgba(tester, a);
  final pb = await _rgba(tester, b);
  var max = 0;
  for (var i = 0; i < pa.length; i++) {
    max = math.max(max, (pa[i] - pb[i]).abs());
  }
  return max;
}

Future<String> _average(WidgetTester tester, ui.Image image) async {
  final p = await _rgba(tester, image);
  final sum = [0, 0, 0];
  for (var i = 0; i < p.length; i += 4) {
    for (var c = 0; c < 3; c++) {
      sum[c] += p[i + c];
    }
  }
  final n = p.length ~/ 4;
  final hex = sum.map((s) => (s / n).round().toRadixString(16).padLeft(2, '0'));
  return '#${hex.join().toUpperCase()}';
}

void _write(String path, List<int> bytes) {
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes);
}

void _writeImageSet(String name, Map<int, Uint8List> scales) {
  final dir = '$_ios/$name.imageset';
  final images = [
    for (final MapEntry(key: scale, value: png) in scales.entries) ...[
      () {
        final file = scale == 1 ? '$name.png' : '$name@${scale}x.png';
        _write('$dir/$file', png);
        return {'filename': file, 'idiom': 'universal', 'scale': '${scale}x'};
      }(),
    ],
  ];
  _write(
    '$dir/Contents.json',
    utf8.encode(
      '${const JsonEncoder.withIndent('  ').convert({
        'images': images,
        'info': {'author': 'xcode', 'version': 1},
      })}\n',
    ),
  );
}
