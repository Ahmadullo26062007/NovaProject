import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/l10n.dart';
import '../../core/money/money.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import 'data/money_providers.dart';
import 'data/recurring.dart';
import 'presentation/recurring_form.dart';

/// Rent, internet, salary: rules that record a transaction (or remind) on schedule.
class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.recurringTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'recurring-add',
        onPressed: () => showRecurringForm(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.add),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(recurringProvider.future),
        child: switch (ref.watch(recurringProvider)) {
          AsyncData(:final value) => ListView(
            padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.s, NovaSpace.screen, 96),
            children: [
              if (value.isEmpty)
                NovaEmptyState(icon: Icons.event_repeat_rounded, title: l10n.recurringEmptyTitle, message: l10n.recurringEmptyBody)
              else
                for (final r in value) ...[RecurringTile(rule: r), const SizedBox(height: NovaSpace.m)],
            ],
          ),
          AsyncError(:final error) => ListView(
            children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(recurringProvider))],
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class RecurringTile extends ConsumerWidget {
  const RecurringTile({super.key, required this.rule});

  final RecurringRule rule;

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(recurringRepositoryProvider).setActive(rule.id, active: !rule.isActive);
      ref.invalidate(recurringProvider);
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final locale = ref.watch(localeControllerProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final wallets = ref.watch(walletsProvider).value?.wallets ?? const [];
    final category = categories.where((x) => x.id == rule.categoryId).firstOrNull;
    final wallet = wallets.where((w) => w.id == rule.walletId).firstOrNull;
    final income = rule.type == 'income';
    final title = rule.note?.trim().isNotEmpty == true
        ? rule.note!.trim()
        : (category?.name ?? (income ? l10n.typeIncome : l10n.typeExpense));

    return Opacity(
      opacity: rule.isActive ? 1 : 0.6,
      child: NovaCard(
        onTap: () => showRecurringForm(context, existing: rule),
        padding: const EdgeInsets.all(NovaSpace.m),
        child: Row(
          children: [
            Icon(Icons.event_repeat_rounded, color: income ? c.success : c.textSecondary),
            const SizedBox(width: NovaSpace.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                  Text(
                    [
                      recurringFrequencyLabel(l10n, rule.frequency),
                      if (wallet != null) wallet.name,
                      rule.isActive
                          ? l10n.recurringNext(DateFormat.MMMd(locale.toLanguageTag()).format(rule.nextRunOn))
                          : l10n.recurringPaused,
                    ].join(' · '),
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(MoneyFormat.format(rule.amount, locale), style: text.titleSmall?.copyWith(color: income ? c.success : null)),
                PopupMenuButton<String>(
                  tooltip: rule.isActive ? l10n.recurringPause : l10n.recurringResume,
                  padding: EdgeInsets.zero,
                  onSelected: (_) => _toggle(context, ref),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'toggle', child: Text(rule.isActive ? l10n.recurringPause : l10n.recurringResume)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
