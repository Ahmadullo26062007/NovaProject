import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/nova_colors.dart';

/// Shown only when something waits to sync or needs a decision.
class SyncIndicator extends ConsumerWidget {
  const SyncIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(outboxCountProvider).value ?? 0;
    final conflicts = ref.watch(syncConflictsProvider).value?.length ?? 0;
    if (pending == 0 && conflicts == 0) return const SizedBox.shrink();
    final l10n = context.l10n;
    return IconButton(
      tooltip: conflicts > 0 ? l10n.syncConflictsTitle : l10n.syncPending(pending),
      icon: Badge(
        backgroundColor: conflicts > 0 ? context.nova.warning : null,
        label: Text('${conflicts > 0 ? conflicts : pending}'),
        child: Icon(conflicts > 0 ? Icons.sync_problem_rounded : Icons.cloud_upload_outlined),
      ),
      onPressed: () => context.push(Routes.sync),
    );
  }
}
