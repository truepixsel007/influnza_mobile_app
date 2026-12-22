import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/theme/app_theme.dart';

/// "Version 1.0.0 (1)" in small muted text, for the foot of the Profile
/// screens. The version and build number come from the installed app
/// (`CFBundleShortVersionString` and `CFBundleVersion` on iOS, `versionName`
/// and `versionCode` on Android), which both take from `version:` in
/// pubspec.yaml, so the label follows each release without code changes.
class AppVersionLabel extends StatelessWidget {
  const AppVersionLabel({super.key});

  /// Read once per launch; the installed version cannot change while the
  /// app runs. Null where the platform can't say, such as in widget tests.
  static final Future<String?> _label = () async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isEmpty) return null;
      final build = info.buildNumber;
      return build.isEmpty || build == info.version
          ? 'Version ${info.version}'
          : 'Version ${info.version} ($build)';
    } on Object {
      return null;
    }
  }();

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: _label,
    builder: (context, snapshot) {
      final label = snapshot.data;
      return Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 4),
        child: Text(
          label ?? '',
          textAlign: TextAlign.center,
          style: context.text.labelSmall.muted(context),
        ),
      );
    },
  );
}
