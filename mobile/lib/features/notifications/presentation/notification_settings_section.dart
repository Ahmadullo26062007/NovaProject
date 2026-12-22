import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/widgets/nova_sheets.dart';
import '../../../core/widgets/nova_states.dart';
import '../data/notification_models.dart';
import '../data/notifications_repository.dart';

/// Settings sheet part: push on/off and quiet hours (saved on the server, so they apply
/// to every device and to the scheduler).
class NotificationSettingsSection extends ConsumerStatefulWidget {
  const NotificationSettingsSection({super.key});

  @override
  ConsumerState<NotificationSettingsSection> createState() => _NotificationSettingsSectionState();
}

class _NotificationSettingsSectionState extends ConsumerState<NotificationSettingsSection> {
  NotificationSettings? _local;
  bool _saving = false;

  Future<void> _save(Future<NotificationSettings> Function(NotificationsRepository repo) change) async {
    setState(() => _saving = true);
    try {
      final saved = await change(ref.read(notificationsRepositoryProvider));
      if (mounted) setState(() => _local = saved);
    } catch (e) {
      if (mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static TimeOfDay _parse(String? hhmm, TimeOfDay fallback) {
    final parts = hhmm?.split(':');
    if (parts == null || parts.length < 2) return fallback;
    return TimeOfDay(hour: int.tryParse(parts[0]) ?? fallback.hour, minute: int.tryParse(parts[1]) ?? fallback.minute);
  }

  static String _format(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickQuietHours(NotificationSettings s) async {
    final l10n = context.l10n;
    final start = await showTimePicker(
      context: context,
      helpText: l10n.quietHoursFrom,
      initialTime: _parse(s.quietStart, const TimeOfDay(hour: 22, minute: 0)),
    );
    if (start == null || !mounted) return;
    final end = await showTimePicker(
      context: context,
      helpText: l10n.quietHoursTo,
      initialTime: _parse(s.quietEnd, const TimeOfDay(hour: 7, minute: 0)),
    );
    if (end == null || !mounted) return;
    await _save((repo) => repo.updateSettings(quiet: (_format(start), _format(end))));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.nova;
    final async = ref.watch(notificationSettingsProvider);
    final s = _local ?? async.value;
    if (s == null) {
      return async.hasError
          ? NovaErrorState(error: async.error!, compact: true, onRetry: () => ref.invalidate(notificationSettingsProvider))
          : const LinearProgressIndicator();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.notificationsEnabledLabel),
          subtitle: Text(l10n.notificationsEnabledHint, style: TextStyle(color: c.textTertiary)),
          value: s.enabled,
          onChanged: _saving ? null : (v) => _save((repo) => repo.updateSettings(enabled: v)),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          enabled: !_saving && s.enabled,
          leading: const Icon(Icons.bedtime_outlined),
          title: Text(l10n.quietHoursLabel),
          subtitle: Text(
            s.hasQuietHours
                ? '${l10n.quietHoursRange(s.quietStart!.substring(0, 5), s.quietEnd!.substring(0, 5))} · ${l10n.quietHoursHint}'
                : l10n.quietHoursOff,
            style: TextStyle(color: c.textTertiary),
          ),
          trailing: s.hasQuietHours
              ? IconButton(
                  tooltip: l10n.quietHoursClear,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _saving ? null : () => _save((repo) => repo.updateSettings(clearQuiet: true)),
                )
              : null,
          onTap: () => _pickQuietHours(s),
        ),
      ],
    );
  }
}
