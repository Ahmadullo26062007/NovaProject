import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/money/money.dart';
import '../../core/providers.dart';
import '../../core/theme/nova_colors.dart';
import '../../core/theme/nova_tokens.dart';
import '../../core/theme/nova_typography.dart';
import '../../core/widgets/nova_card.dart';
import '../../core/widgets/nova_states.dart';
import '../auth/presentation/auth_controller.dart';
import '../settings/settings_sheet.dart';

/// Balance summary from GET /wallets (meta.totals per currency).
class BalanceSummary {
  const BalanceSummary({required this.totals, required this.walletCount});

  final List<Money> totals;
  final int walletCount;
}

final balanceSummaryProvider = FutureProvider.autoDispose<BalanceSummary>((ref) async {
  final result = await ref.watch(apiClientProvider).get('/wallets');
  final totals = ((result.meta['totals'] as List?) ?? const [])
      .map((e) => (e as Map).cast<String, Object?>())
      .map((t) => Money.parse(t['total']! as String, t['currency']! as String))
      .toList();
  return BalanceSummary(totals: totals, walletCount: result.list.length);
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting(BuildContext context, String name) {
    final hour = DateTime.now().hour;
    final l10n = context.l10n;
    if (hour >= 5 && hour < 12) return l10n.greetingMorning(name);
    if (hour >= 12 && hour < 18) return l10n.greetingAfternoon(name);
    return l10n.greetingEvening(name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider).value;
    final user = auth is Authenticated ? auth.user : null;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(balanceSummaryProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(NovaSpace.screen),
            children: [
              Row(
                children: [
                  Expanded(child: Text(_greeting(context, user?.firstName ?? ''), style: text.headlineMedium, maxLines: 2)),
                  IconButton(
                    tooltip: context.l10n.settingsTitle,
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () => showSettingsSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: NovaSpace.xl),
              _BalanceCard(currency: user?.baseCurrency ?? 'UZS'),
              const SizedBox(height: NovaSpace.xxl),
              NovaCard(
                variant: NovaCardVariant.outlined,
                child: NovaEmptyState(
                  icon: Icons.dashboard_customize_outlined,
                  title: context.l10n.homeSoonTitle,
                  message: context.l10n.homeSoonBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends ConsumerWidget {
  const _BalanceCard({required this.currency});

  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(balanceSummaryProvider);
    final locale = ref.watch(localeControllerProvider);
    final text = Theme.of(context).textTheme;
    final onAurora = text.bodyMedium!.copyWith(color: Colors.white.withValues(alpha: 0.85));

    return NovaCard(
      variant: NovaCardVariant.aurora,
      padding: const EdgeInsets.all(NovaSpace.xl),
      child: switch (summary) {
        AsyncData(:final value) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.totalBalance, style: onAurora),
            const SizedBox(height: NovaSpace.s),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                MoneyFormat.format(value.totals.firstWhere((m) => m.currency == currency, orElse: () => Money.zero(currency)), locale),
                style: NovaTypography.balance.copyWith(color: Colors.white),
              ),
            ),
            for (final other in value.totals.where((m) => m.currency != currency)) Text(MoneyFormat.format(other, locale), style: onAurora),
            const SizedBox(height: NovaSpace.s),
            Text(context.l10n.walletsCount(value.walletCount), style: onAurora),
          ],
        ),
        AsyncError(:final error) => Theme(
          data: Theme.of(context).copyWith(
            extensions: [context.nova.copyWith(textSecondary: Colors.white, error: Colors.white, textTertiary: Colors.white)],
          ),
          child: NovaErrorState(error: error, compact: true, onRetry: () => ref.invalidate(balanceSummaryProvider)),
        ),
        _ => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.totalBalance, style: onAurora),
            const SizedBox(height: NovaSpace.m),
            const Opacity(opacity: 0.5, child: NovaSkeleton(width: 220, height: 40)),
            const SizedBox(height: NovaSpace.m),
            const Opacity(opacity: 0.5, child: NovaSkeleton(width: 90)),
          ],
        ),
      },
    );
  }
}
