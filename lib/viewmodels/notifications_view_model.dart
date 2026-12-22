import '../models/app_notification.dart';
import '../services/notification_service.dart';
import 'base_view_model.dart';

/// The bell: unread count and the latest notifications.
class NotificationsViewModel extends BaseViewModel {
  NotificationsViewModel(this._service);

  final NotificationService _service;

  List<AppNotification> _items = const [];
  int _unread = 0;
  LoadStatus _status = LoadStatus.ready;
  String? _error;

  List<AppNotification> get items => _items;
  int get unread => _unread;
  LoadStatus get status => _status;
  String? get error => _error;

  Future<void> refreshCount() async {
    try {
      _unread = await _service.unreadCount();
      notifyListeners();
    } on Object {
      // The badge keeps its last value.
    }
  }

  Future<void> load() async {
    _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final page = await _service.list();
      _items = page.items;
      _unread = page.unread;
      _status = LoadStatus.ready;
    } on Object catch (e) {
      _status = LoadStatus.failed;
      _error = messageOf(e);
    }
    notifyListeners();
  }

  Future<void> markRead(AppNotification notification) async {
    if (notification.read) return;
    _items = [
      for (final n in _items) n.id == notification.id ? n.markedRead() : n,
    ];
    _unread = (_unread - 1).clamp(0, _unread);
    notifyListeners();
    await attempt(() => _service.markRead(notification.id));
  }

  Future<String?> markAllRead() async {
    final error = await attempt(_service.markAllRead);
    if (error == null) {
      _items = [for (final n in _items) n.markedRead()];
      _unread = 0;
      notifyListeners();
    }
    return error;
  }

  void clear() {
    _items = const [];
    _unread = 0;
    notifyListeners();
  }
}
