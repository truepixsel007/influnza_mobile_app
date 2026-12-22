import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The creators each brand has saved with the heart.
///
/// Kept on this device, as the API has no endpoint for them yet. Once it
/// does, only this class has to change.
class FavouritesService {
  const FavouritesService();

  /// Nothing secret, but the app already carries this storage.
  static const _storage = FlutterSecureStorage();

  /// Guests have a list of their own, kept under no user id.
  static String _key(String? userId) => 'favourites_${userId ?? 'guest'}';

  /// The ids saved by [userId], or by the guest when null.
  Future<Set<String>> load(String? userId) async {
    try {
      final saved = await _storage.read(key: _key(userId));
      return saved == null
          ? {}
          : {...(jsonDecode(saved) as List).whereType<String>()};
    } on Object {
      // Unreadable storage only means starting with none.
      return {};
    }
  }

  /// False when they could not be stored.
  Future<bool> save(String? userId, Set<String> creatorIds) async {
    try {
      await _storage.write(
        key: _key(userId),
        value: jsonEncode([...creatorIds]),
      );
      return true;
    } on Exception {
      return false;
    }
  }

  /// Hands what was saved as a guest to [userId] on signing in, and returns
  /// everything they have saved.
  Future<Set<String>> loadSignedIn(String userId) async {
    final own = await load(userId);
    final guest = await load(null);
    if (guest.isEmpty) return own;
    final all = {...own, ...guest};
    if (await save(userId, all)) await save(null, {});
    return all;
  }
}
