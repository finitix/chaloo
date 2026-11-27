enum NotificationKind {
  airpool,
  buddy,
  train,
  exchange,
  chat,
  system,
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final NotificationKind kind;
  final DateTime createdAt;
  bool read;
  final String? targetId;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.createdAt,
    this.read = false,
    this.targetId,
  });
}
