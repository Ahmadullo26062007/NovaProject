import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/routes.dart';
import '../data/notifications_repository.dart';

/// Bell with the unread count; the count refreshes after the list is closed.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    return IconButton(
      tooltip: unread > 0 ? '${l10n.notificationsTitle} · ${l10n.notificationsUnread(unread)}' : l10n.notificationsTitle,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_none_rounded),
      ),
      onPressed: () async {
        await context.push(Routes.notifications);
        ref.invalidate(unreadCountProvider);
      },
    );
  }
}
