import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/app_notification.dart';

/// In-app notifications for brands and creators (`/notifications`).
class NotificationService {
  NotificationService(this._api);

  final ApiClient _api;

  /// The latest notifications, newest first, and how many are unread in all,
  /// which can be more than the unread ones on this page.
  Future<({List<AppNotification> items, int unread})> list({
    bool unreadOnly = false,
    int limit = 30,
  }) async {
    final body = await _api.get('/notifications', query: {
      if (unreadOnly) 'unread': 'true',
      'limit': limit,
    });
    final items = listOf(
      body,
      ['notifications'],
    ).map(AppNotification.fromJson).toList();
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    return (
      items: items,
      unread: json.integer(['unreadCount']) ?? items.where((n) => !n.read).length,
    );
  }

  Future<int> unreadCount() async {
    final body = await _api.get('/notifications/unread-count');
    if (body is num) return body.toInt();
    return objectOf(body).whole(['count', 'unread', 'unreadCount']);
  }

  Future<void> markRead(String id) => _api.post('/notifications/$id/read');

  Future<void> markAllRead() => _api.post('/notifications/read-all');
}
