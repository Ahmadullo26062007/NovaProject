/// Notification history and settings (docs/API.md §2.9).
library;

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.createdAt,
    this.body,
    this.data = const {},
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, Object?> j) => AppNotification(
    id: j['id']! as String,
    type: j['type'] as String? ?? '',
    title: j['title'] as String? ?? '',
    body: j['body'] as String?,
    data: (j['data'] as Map?)?.cast<String, Object?>() ?? const {},
    readAt: j['read_at'] == null ? null : DateTime.parse(j['read_at']! as String),
    createdAt: DateTime.parse(j['created_at']! as String),
  );

  final String id;

  /// reminder | budget_threshold | debt_due | recurring_due | …
  final String type;
  final String title;
  final String? body;
  final Map<String, Object?> data;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isRead => readAt != null;

  AppNotification markedRead(DateTime at) =>
      AppNotification(id: id, type: type, title: title, body: body, data: data, readAt: readAt ?? at, createdAt: createdAt);
}

class NotificationPage {
  const NotificationPage(this.items, {this.nextCursor, this.unreadCount = 0});

  final List<AppNotification> items;
  final String? nextCursor;
  final int unreadCount;
}

/// Push on/off and the quiet-hours window ("22:00"–"07:00", local time).
class NotificationSettings {
  const NotificationSettings({required this.enabled, this.quietStart, this.quietEnd});

  factory NotificationSettings.fromJson(Map<String, Object?> j) => NotificationSettings(
    enabled: j['notifications_enabled'] as bool? ?? true,
    quietStart: j['quiet_hours_start'] as String?,
    quietEnd: j['quiet_hours_end'] as String?,
  );

  final bool enabled;
  final String? quietStart;
  final String? quietEnd;

  bool get hasQuietHours => quietStart != null && quietEnd != null;
}
