import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/app_notification.dart';

/// In-app notifications for brands and creators (`/notifications`).
class NotificationService {
  NotificationService(this._api);

  final ApiClient _api;

  /// Newest first.
  Future<List<AppNotification>> list({bool unreadOnly = false, int limit = 30}) async =>
      listOf(
        await _api.get('/notifications', query: {
          if (unreadOnly) 'unread': 'true',
          'limit': limit,
        }),
        ['notifications'],
      ).map(AppNotification.fromJson).toList();

  Future<int> unreadCount() async {
    final body = await _api.get('/notifications/unread-count');
    if (body is num) return body.toInt();
    return objectOf(body).whole(['count', 'unread', 'unreadCount']);
  }

  Future<void> markRead(String id) => _api.post('/notifications/$id/read');

  Future<void> markAllRead() => _api.post('/notifications/read-all');
}
