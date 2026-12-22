import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'base_view_model.dart';

/// Light or dark mode, remembered on this device. Light until the user picks
/// dark, whatever the phone itself is set to.
class ThemeViewModel extends BaseViewModel {
  static const _key = 'dark_mode';

  /// Nothing secret, but the app already carries this storage. Adding
  /// shared_preferences for one switch made the APK 0.6 MB larger.
  static const _storage = FlutterSecureStorage();

  bool _isDark = false;
  bool _chosen = false;

  bool get isDark => _isDark;
  ThemeMode get mode => _isDark ? ThemeMode.dark : ThemeMode.light;

  /// Applies the choice saved by an earlier launch.
  Future<void> load() async {
    try {
      final saved = await _storage.read(key: _key);
      // A tap while this was loading wins.
      if (saved != 'true' || _chosen) return;
      _isDark = true;
      notifyListeners();
    } on Exception {
      // Without storage, the app opens in light mode.
    }
  }

  Future<void> toggle() async {
    _chosen = true;
    _isDark = !_isDark;
    notifyListeners();
    try {
      await _storage.write(key: _key, value: '$_isDark');
    } on Exception {
      // The choice still holds until the app closes.
    }
  }
}
