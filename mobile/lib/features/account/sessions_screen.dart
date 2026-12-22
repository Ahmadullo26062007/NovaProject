import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/l10n.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import 'data/account_models.dart';
import 'data/account_repository.dart';

/// Devices signed in to this account. This device signs out via "Log out", not here.
class SessionsScreen extends ConsumerWidget {
  const SessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.sessionsTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(sessionsProvider.future),
        child: switch (ref.watch(sessionsProvider)) {
          AsyncData(:final value) => ListView(
            padding: const EdgeInsets.all(NovaSpace.screen),
            children: [
              for (final s in [...value]..sort((a, b) => (b.current ? 1 : 0) - (a.current ? 1 : 0))) ...[
                _SessionTile(session: s),
                const SizedBox(height: NovaSpace.m),
              ],
            ],
          ),
          AsyncError(:final error) => ListView(
            children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(sessionsProvider))],
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _SessionTile extends ConsumerWidget {
  const _SessionTile({required this.session});

  final Session session;

  IconData get _icon => switch (session.platform) {
    'android' || 'ios' => Icons.smartphone_rounded,
    'web' => Icons.language_rounded,
    _ => Icons.devices_other_rounded,
  };

  Future<void> _revoke(BuildContext context, WidgetRef ref, String name) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l10n.sessionsRevokeTitle,
      message: l10n.sessionsRevokeBody(name),
      confirmLabel: l10n.sessionsRevoke,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(accountRepositoryProvider).revokeSession(session.id);
      ref.invalidate(sessionsProvider);
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider).toLanguageTag();
    final name = session.name ?? l10n.sessionsUnknownDevice;
    final seen = session.lastSeenAt;
    return NovaCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(_icon),
        title: Text(name),
        subtitle: Text(
          session.current
              ? l10n.sessionsCurrent
              : [
                  if (seen != null) l10n.sessionsLastSeen(DateFormat.yMMMd(locale).add_Hm().format(seen)),
                  if (session.appVersion != null) 'v${session.appVersion}',
                ].join(' · '),
        ),
        trailing: session.current
            ? const Icon(Icons.check_circle_rounded)
            : TextButton(onPressed: () => _revoke(context, ref, name), child: Text(l10n.sessionsRevoke)),
      ),
    );
  }
}
