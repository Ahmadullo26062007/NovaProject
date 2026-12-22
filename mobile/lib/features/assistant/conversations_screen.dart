import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/l10n.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import 'data/assistant_models.dart';
import 'data/assistant_repository.dart';

/// Past chats, most recent first; pops with the chosen conversation id. Delete is a soft delete on the server.
class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref, Conversation conversation) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(context, title: l10n.assistantDeleteTitle, message: l10n.assistantDeleteBody);
    if (!ok || !context.mounted) return;
    try {
      await ref.read(assistantRepositoryProvider).delete(conversation.id);
      ref.invalidate(conversationsProvider);
      if (context.mounted) showSnack(context, l10n.deleted);
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(conversationsProvider);
    final locale = ref.watch(localeControllerProvider).toLanguageTag();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.assistantHistory)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(conversationsProvider.future),
        child: switch (async) {
          AsyncData(:final value) when value.isEmpty => ListView(
            children: [NovaEmptyState(icon: Icons.forum_outlined, title: l10n.assistantNoHistory)],
          ),
          AsyncData(:final value) => ListView.separated(
            itemCount: value.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final conversation = value[i];
              final at = conversation.lastMessageAt?.toLocal();
              return ListTile(
                leading: const Icon(Icons.chat_bubble_outline_rounded),
                title: Text(conversation.title ?? l10n.assistantUntitled, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: at == null
                    ? null
                    : Text(DateFormat.MMMd(locale).add_Hm().format(at), style: TextStyle(color: context.nova.textTertiary)),
                trailing: IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _delete(context, ref, conversation),
                ),
                onTap: () => context.pop(conversation.id),
              );
            },
          ),
          AsyncError(:final error) => ListView(
            children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(conversationsProvider))],
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}
