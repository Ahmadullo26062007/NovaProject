import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_banner.dart';
import '../../core/widgets/nova_button.dart';
import '../../core/widgets/nova_card.dart';

/// Offline sync status and the changes the server did not take (docs/DEVELOPMENT.md §8.3):
/// the user decides, nothing is dropped silently.
class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(syncControllerProvider);
    final pending = ref.watch(outboxCountProvider).value ?? 0;
    final conflicts = ref.watch(syncConflictsProvider).value ?? const <SyncConflict>[];
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncTitle)),
      body: ListView(
        padding: const EdgeInsets.all(NovaSpace.screen),
        children: [
          if (status.offline) ...[NovaBanner(text: l10n.syncOffline, tone: NovaBannerTone.info), const SizedBox(height: NovaSpace.m)],
          NovaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pending > 0 ? l10n.syncPending(pending) : l10n.syncAllSynced, style: text.titleMedium),
                if (status.lastSyncedAt != null) ...[
                  const SizedBox(height: NovaSpace.xs),
                  Text(
                    l10n.syncLastSynced(DateFormat.Hm(locale).format(status.lastSyncedAt!.toLocal())),
                    style: text.bodySmall!.copyWith(color: context.nova.textSecondary),
                  ),
                ],
                const SizedBox(height: NovaSpace.m),
                NovaButton(
                  label: l10n.syncNow,
                  icon: Icons.sync_rounded,
                  loading: status.running,
                  variant: NovaButtonVariant.secondary,
                  onPressed: () => ref.read(syncControllerProvider.notifier).syncNow(),
                ),
              ],
            ),
          ),
          if (conflicts.isNotEmpty) ...[
            const SizedBox(height: NovaSpace.xl),
            Text(l10n.syncConflictsTitle, style: text.titleMedium),
            const SizedBox(height: NovaSpace.s),
            for (final c in conflicts) ...[ConflictCard(conflict: c), const SizedBox(height: NovaSpace.m)],
          ],
        ],
      ),
    );
  }
}

class ConflictCard extends ConsumerWidget {
  const ConflictCard({super.key, required this.conflict});

  final SyncConflict conflict;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final engine = ref.read(syncEngineProvider);
    final mine = (jsonDecode(conflict.localData) as Map).cast<String, Object?>();
    final server = conflict.serverRecord == null ? null : (jsonDecode(conflict.serverRecord!) as Map).cast<String, Object?>();
    final fields = (jsonDecode(conflict.fields) as List).cast<String>();
    final shown = fields.isNotEmpty ? fields : mine.keys.toList();
    final changed = conflict.status == 'conflict' && conflict.reason == 'changed' && server != null;

    final entity = switch (conflict.entity) {
      'transactions' => l10n.syncEntityTransactions,
      'tasks' => l10n.syncEntityTasks,
      'goals' => l10n.syncEntityGoals,
      'habit_logs' => l10n.syncEntityHabitLogs,
      _ => conflict.entity,
    };
    final why = switch ((conflict.status, conflict.reason)) {
      ('conflict', 'deleted') => l10n.syncConflictDeleted,
      ('conflict', _) => l10n.syncConflictChanged,
      _ => conflict.message ?? l10n.syncConflictRejected,
    };

    return NovaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.sync_problem_rounded, color: c.warning, size: 20),
              const SizedBox(width: NovaSpace.s),
              Expanded(child: Text(entity, style: text.titleSmall)),
            ],
          ),
          const SizedBox(height: NovaSpace.xs),
          Text(why, style: text.bodyMedium!.copyWith(color: c.textSecondary)),
          const SizedBox(height: NovaSpace.m),
          _Values(label: l10n.syncMine, values: [for (final f in shown) mine[f]]),
          if (server != null) ...[
            const SizedBox(height: NovaSpace.xs),
            _Values(label: l10n.syncServer, values: [for (final f in shown) server[f]]),
          ],
          const SizedBox(height: NovaSpace.m),
          Wrap(
            spacing: NovaSpace.s,
            runSpacing: NovaSpace.s,
            children: [
              NovaButton(
                label: changed ? l10n.syncKeepServer : l10n.syncDiscard,
                size: NovaButtonSize.sm,
                variant: NovaButtonVariant.secondary,
                onPressed: () => engine.discard(conflict),
              ),
              if (changed)
                NovaButton(
                  label: l10n.syncKeepMine,
                  size: NovaButtonSize.sm,
                  onPressed: () async {
                    await engine.keepMine(conflict);
                    await ref.read(syncControllerProvider.notifier).syncNow();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Values extends StatelessWidget {
  const _Values({required this.label, required this.values});

  final String label;
  final List<Object?> values;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = values.where((v) => v != null && '$v'.isNotEmpty).map((v) => '$v').join(' · ');
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: text.bodySmall!.copyWith(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: shown.isEmpty ? '—' : shown, style: text.bodySmall),
        ],
      ),
    );
  }
}
