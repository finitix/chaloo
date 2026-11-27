import '../models/models.dart';

abstract class NotificationRepository {
  List<AppNotification> get items;
  int get unreadCount;
  void add(AppNotification notification);
  void markRead(String id);
  void markAllRead();
  void clear();
  void reset();
}

class MockNotificationRepository implements NotificationRepository {
  final List<AppNotification> _items = [];

  MockNotificationRepository();

  @override
  List<AppNotification> get items => List.unmodifiable(_items);

  @override
  int get unreadCount => _items.where((n) => !n.read).length;

  @override
  void add(AppNotification notification) => _items.insert(0, notification);

  @override
  void markRead(String id) {
    for (final notification in _items) {
      if (notification.id == id) notification.read = true;
    }
  }

  @override
  void markAllRead() {
    for (final notification in _items) {
      notification.read = true;
    }
  }

  @override
  void clear() => _items.clear();

  @override
  void reset() {
    _items.clear();
  }
}
