import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/money/money.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_sheets.dart';
import '../../core/widgets/nova_states.dart';
import 'data/account_models.dart';
import 'data/account_repository.dart';

/// Free / Plus / Pro side by side. Choosing a paid plan asks the server, which answers
/// "payments are not connected yet" until a real provider exists (no fake checkout).
class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final plans = ref.watch(plansProvider);
    final current = ref.watch(subscriptionProvider).value?.plan.code;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.plansTitle)),
      body: switch (plans) {
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.all(NovaSpace.screen),
          children: [
            for (final p in value) ...[PlanCard(plan: p, current: p.code == current), const SizedBox(height: NovaSpace.l)],
          ],
        ),
        AsyncError(:final error) => NovaErrorState(error: error, onRetry: () => ref.invalidate(plansProvider)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class PlanCard extends ConsumerWidget {
  const PlanCard({super.key, required this.plan, required this.current});

  final Plan plan;
  final bool current;

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(accountRepositoryProvider).checkout(plan.code);
      ref.invalidate(subscriptionProvider);
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, NovaErrorState.messageFor(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final locale = ref.watch(localeControllerProvider);
    String count(String key) => plan.limit(key)?.toString() ?? l10n.planUnlimited;
    final lines = <(bool, String)>[
      (true, l10n.planLimitGoals(count('active_goals'))),
      (true, l10n.planLimitAi(count('ai_messages_per_day'))),
      (true, l10n.planLimitAnalytics(count('analytics_months'))),
      (plan.features['habits'] ?? false, l10n.planFeatureHabits),
      (plan.features['advanced_analytics'] ?? false, l10n.planFeatureAnalytics),
      (plan.features['memory'] ?? false, l10n.planFeatureMemory),
      // Voice is in the Pro plan definition but not built yet — not advertised until it ships.
    ];
    return NovaCard(
      padding: const EdgeInsets.all(NovaSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(plan.name, style: text.titleLarge)),
              if (current)
                Chip(
                  label: Text(l10n.planCurrent),
                  backgroundColor: scheme.primaryContainer,
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          Text(
            plan.isFree ? l10n.planFree : l10n.planPerMonth(MoneyFormat.format(plan.price, locale)),
            style: text.titleMedium?.copyWith(color: scheme.primary),
          ),
          const SizedBox(height: NovaSpace.m),
          for (final (on, label) in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    on ? Icons.check_rounded : Icons.remove_rounded,
                    size: 18,
                    color: on ? context.nova.success : context.nova.textSecondary,
                  ),
                  const SizedBox(width: NovaSpace.s),
                  Expanded(
                    child: Text(label, style: text.bodyMedium?.copyWith(color: on ? null : context.nova.textSecondary)),
                  ),
                ],
              ),
            ),
          if (!current && !plan.isFree) ...[
            const SizedBox(height: NovaSpace.m),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => _choose(context, ref), child: Text(l10n.planChoose)),
            ),
          ],
        ],
      ),
    );
  }
}
