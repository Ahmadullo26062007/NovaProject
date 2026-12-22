import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import 'notification_models.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) => NotificationsRepository(ref.watch(apiClientProvider)));

/// Bell badge: one tiny request (`per_page=1`) for `meta.unread_count`.
final unreadCountProvider = FutureProvider.autoDispose<int>(
  (ref) async => (await ref.watch(notificationsRepositoryProvider).page(perPage: 1)).unreadCount,
);

final notificationSettingsProvider = FutureProvider.autoDispose<NotificationSettings>(
  (ref) => ref.watch(notificationsRepositoryProvider).settings(),
);

class NotificationsRepository {
  NotificationsRepository(this._api);

  final ApiClient _api;

  Future<NotificationPage> page({String? cursor, int perPage = 30}) async {
    final r = await _api.get('/notifications', query: {'per_page': perPage, 'cursor': ?cursor});
    final pagination = r.meta['pagination'] is Map ? (r.meta['pagination']! as Map).cast<String, Object?>() : const <String, Object?>{};
    return NotificationPage(
      r.list.map(AppNotification.fromJson).toList(),
      nextCursor: pagination['next_cursor'] as String?,
      unreadCount: (r.meta['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> markRead(String id) => _api.post('/notifications/$id/read');

  Future<void> markAllRead() => _api.post('/notifications/read-all');

  Future<NotificationSettings> settings() async => NotificationSettings.fromJson((await _api.get('/settings')).map);

  /// [quiet] null clears the window; omit fields that do not change.
  Future<NotificationSettings> updateSettings({bool? enabled, (String, String)? quiet, bool clearQuiet = false}) async {
    final body = <String, Object?>{
      'notifications_enabled': ?enabled,
      if (quiet != null) ...{'quiet_hours_start': quiet.$1, 'quiet_hours_end': quiet.$2},
      if (clearQuiet) ...{'quiet_hours_start': null, 'quiet_hours_end': null},
    };
    return NotificationSettings.fromJson((await _api.patch('/settings', body: body)).map);
  }

  /// Attaches this installation's push token (null = stop push here).
  Future<void> registerDevice(Map<String, Object?> device, String? pushToken) =>
      _api.post('/devices', body: {...device, 'fcm_token': pushToken});
}
