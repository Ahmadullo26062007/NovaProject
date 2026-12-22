import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import 'data/notification_models.dart';
import 'data/notifications_repository.dart';

/// Notification history (newest first). Opening one marks it read and goes where it points.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _scroll = ScrollController();
  List<AppNotification> _items = const [];
  String? _cursor;
  int _unread = 0;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final page = await ref.read(notificationsRepositoryProvider).page();
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _cursor = page.nextCursor;
        _unread = page.unreadCount;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _maybeLoadMore() async {
    if (_cursor == null || _loadingMore || _scroll.position.extentAfter > 300) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(notificationsRepositoryProvider).page(cursor: _cursor);
      if (mounted) {
        setState(() {
          _items = [..._items, ...page.items];
          _cursor = page.nextCursor;
        });
      }
    } catch (_) {
      // The next scroll tries again.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _markAllRead() async {
    final previous = (_items, _unread);
    final now = DateTime.now();
    setState(() {
      _items = [for (final n in _items) n.markedRead(now)];
      _unread = 0;
    });
    try {
      await ref.read(notificationsRepositoryProvider).markAllRead();
      ref.invalidate(unreadCountProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _items = previous.$1;
        _unread = previous.$2;
      });
      showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  Future<void> _open(AppNotification n) async {
    if (!n.isRead) {
      setState(() {
        _items = [for (final x in _items) x.id == n.id ? x.markedRead(DateTime.now()) : x];
        _unread = (_unread - 1).clamp(0, _unread);
      });
      // Best effort: the badge reloads either way.
      unawaited(ref.read(notificationsRepositoryProvider).markRead(n.id).then((_) => ref.invalidate(unreadCountProvider), onError: (_) {}));
    }
    final target = destinationFor(n);
    if (target != null && mounted) context.go(target);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          if (_unread > 0)
            IconButton(tooltip: l10n.notificationsMarkAllRead, icon: const Icon(Icons.done_all_rounded), onPressed: _markAllRead),
        ],
      ),
      body: RefreshIndicator(onRefresh: _load, child: _body()),
    );
  }

  Widget _body() {
    final l10n = context.l10n;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _items.isEmpty) {
      return ListView(
        children: [NovaErrorState(error: _error!, onRetry: _load)],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        children: [
          NovaEmptyState(icon: Icons.notifications_none_rounded, title: l10n.notificationsEmptyTitle, message: l10n.notificationsEmptyBody),
        ],
      );
    }
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    return ListView.separated(
      controller: _scroll,
      itemCount: _items.length + (_loadingMore ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) => i >= _items.length
          ? const Padding(
              padding: EdgeInsets.all(NovaSpace.l),
              child: Center(child: CircularProgressIndicator()),
            )
          : NotificationTile(notification: _items[i], locale: locale, onTap: () => _open(_items[i])),
    );
  }
}

/// Where a notification leads in the app; null = nowhere to go.
@visibleForTesting
String? destinationFor(AppNotification n) => switch (n.type) {
  'reminder' => n.data['remindable_type'] == 'task' ? Routes.planner : null,
  'budget_threshold' || 'debt_due' || 'recurring_due' => Routes.money,
  'habit_reminder' => Routes.habits,
  _ => null,
};

class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.notification, required this.locale, required this.onTap});

  final AppNotification notification;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final n = notification;
    final (IconData icon, Color color) = switch (n.type) {
      'reminder' => (Icons.alarm_rounded, NovaBrand.indigo),
      'habit_reminder' => (Icons.local_fire_department_rounded, c.warning),
      'budget_threshold' => (Icons.pie_chart_outline_rounded, c.warning),
      'debt_due' => (Icons.handshake_outlined, NovaBrand.violet),
      'recurring_due' => (Icons.event_repeat_rounded, NovaBrand.cyan),
      _ => (Icons.notifications_none_rounded, c.textSecondary),
    };
    final local = n.createdAt.toLocal();
    final now = DateTime.now();
    final sameDay = local.year == now.year && local.month == now.month && local.day == now.day;
    final when = sameDay ? DateFormat.Hm(locale).format(local) : DateFormat.MMMd(locale).add_Hm().format(local);

    return InkWell(
      onTap: onTap,
      child: Container(
        color: n.isRead ? null : NovaBrand.indigo.withValues(alpha: 0.05),
        padding: const EdgeInsets.symmetric(horizontal: NovaSpace.screen, vertical: NovaSpace.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: NovaSpace.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.title, style: text.titleSmall!.copyWith(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700)),
                  if (n.body != null && n.body!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(n.body!, style: text.bodyMedium!.copyWith(color: c.textSecondary)),
                  ],
                  const SizedBox(height: NovaSpace.xs),
                  Text(when, style: text.bodySmall!.copyWith(color: c.textTertiary)),
                ],
              ),
            ),
            if (!n.isRead)
              Padding(
                padding: const EdgeInsets.only(left: NovaSpace.s, top: NovaSpace.s),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: NovaBrand.indigo, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
