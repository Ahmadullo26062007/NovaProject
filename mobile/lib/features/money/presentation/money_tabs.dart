import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/money/money.dart';
import '../../../core/providers.dart';
import '../../../core/theme/nova_colors.dart';
import '../../../core/theme/nova_tokens.dart';
import '../../../core/widgets/nova_amount_text.dart';
import '../../../core/widgets/nova_button.dart';
import '../../../core/widgets/nova_card.dart';
import '../../../core/widgets/nova_input.dart';
import '../../../core/widgets/nova_states.dart';
import '../data/money_models.dart';
import '../data/money_providers.dart';
import '../data/money_repository.dart';
import '../widgets/money_visuals.dart';
import 'budget_form.dart';
import 'debt_forms.dart';
import 'transaction_form.dart';
import 'wallet_form.dart';

const _listPadding = EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.l, NovaSpace.screen, 96);

Widget _loading() => const Center(child: CircularProgressIndicator());

// ───────────────────────────── Transactions

class TransactionsTab extends ConsumerStatefulWidget {
  const TransactionsTab({super.key});

  @override
  ConsumerState<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends ConsumerState<TransactionsTab> with AutomaticKeepAliveClientMixin {
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(transactionFilterProvider).query ?? '';
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _setFilter(TxFilter f) => ref.read(transactionFilterProvider.notifier).set(f);

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.extentAfter < 400) ref.read(transactionsProvider.notifier).loadMore();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final filter = ref.watch(transactionFilterProvider);
    final state = ref.watch(transactionsProvider);
    final locale = ref.watch(localeControllerProvider);
    final filtered = filter != const TxFilter();

    return RefreshIndicator(
      onRefresh: () => ref.refresh(transactionsProvider.future),
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(NovaSpace.screen, NovaSpace.l, NovaSpace.screen, 0),
              sliver: SliverList.list(
                children: [
                  const _MonthHeader(),
                  const SizedBox(height: NovaSpace.l),
                  NovaInput(
                    controller: _search,
                    hint: l10n.searchNotes,
                    kind: NovaInputKind.search,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) {
                      _debounce?.cancel();
                      _debounce = Timer(const Duration(milliseconds: 350), () => _setFilter(filter.copyWith(query: () => v)));
                    },
                  ),
                  const SizedBox(height: NovaSpace.m),
                  Wrap(
                    spacing: NovaSpace.s,
                    children: [
                      ChoiceChip(
                        label: Text(l10n.allTypes),
                        selected: filter.type == null,
                        onSelected: (_) => _setFilter(filter.copyWith(type: () => null)),
                      ),
                      for (final t in TxType.values)
                        ChoiceChip(
                          label: Text(txTypeLabel(l10n, t)),
                          selected: filter.type == t,
                          onSelected: (on) => _setFilter(filter.copyWith(type: () => on ? t : null)),
                        ),
                    ],
                  ),
                  const SizedBox(height: NovaSpace.s),
                ],
              ),
            ),
            ...switch (state) {
              AsyncValue(value: final TransactionsState s) when s.items.isEmpty => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: filtered
                      ? NovaEmptyState(icon: Icons.search_off_rounded, title: l10n.noResults)
                      : NovaEmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: l10n.noTransactionsTitle,
                          message: l10n.noTransactionsBody,
                          actionLabel: l10n.add,
                          onAction: () => showTransactionForm(context),
                        ),
                ),
              ],
              AsyncValue(value: final TransactionsState s) => [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: NovaSpace.screen),
                  sliver: SliverList.list(children: _grouped(context, s.items, locale)),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 96, top: NovaSpace.m),
                    child: Center(
                      child: s.loadingMore
                          ? const CircularProgressIndicator()
                          : s.loadMoreError != null
                          ? TextButton(
                              onPressed: () => ref.read(transactionsProvider.notifier).loadMore(),
                              child: Text(l10n.loadMoreFailed),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ],
              AsyncError(:final error) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: NovaErrorState(error: error, onRetry: () => ref.invalidate(transactionsProvider)),
                ),
              ],
              _ => [SliverFillRemaining(child: _loading())],
            },
          ],
        ),
      ),
    );
  }

  /// Day headers ("Bugun", "19-dek") with the day's transactions under them.
  List<Widget> _grouped(BuildContext context, List<Transaction> items, Locale locale) {
    final today = clock.now();
    final widgets = <Widget>[];
    DateTime? day;
    for (final tx in items) {
      final local = tx.occurredAt.toLocal();
      final d = DateTime(local.year, local.month, local.day);
      if (d != day) {
        day = d;
        final diff = DateTime(today.year, today.month, today.day).difference(d).inDays;
        final label = switch (diff) {
          0 => context.l10n.today,
          _ => DateFormat.MMMMEEEEd(locale.toLanguageTag()).format(d),
        };
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: NovaSpace.l, bottom: NovaSpace.xs),
            child: Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: context.nova.textTertiary)),
          ),
        );
      }
      widgets.add(TransactionTile(tx));
    }
    return widgets;
  }
}

class _MonthHeader extends ConsumerWidget {
  const _MonthHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(monthTotalsProvider);
    final totals = async.value;
    final text = Theme.of(context).textTheme;
    Widget cell(String label, Widget value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          const SizedBox(height: NovaSpace.xs),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: value),
        ],
      ),
    );
    return NovaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.monthSummaryTitle, style: text.titleMedium),
          const SizedBox(height: NovaSpace.m),
          if (totals == null && async.hasError)
            NovaErrorState(error: async.error!, compact: true, onRetry: () => ref.invalidate(monthTotalsProvider))
          else if (totals == null)
            const NovaSkeleton(height: 24)
          else
            Row(
              children: [
                cell(l10n.incomeLabel, NovaAmountText(totals.income, kind: AmountKind.income)),
                const SizedBox(width: NovaSpace.m),
                cell(l10n.expenseLabel, NovaAmountText(totals.expense, kind: AmountKind.expense)),
                const SizedBox(width: NovaSpace.m),
                cell(l10n.netLabel, NovaAmountText(totals.net)),
              ],
            ),
        ],
      ),
    );
  }
}

class TransactionTile extends ConsumerWidget {
  const TransactionTile(this.tx, {super.key});

  final Transaction tx;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final wallets = ref.watch(walletsProvider).value?.wallets ?? const <Wallet>[];
    String? walletName(String? id) => wallets.where((w) => w.id == id).firstOrNull?.name;

    final title = switch (tx.type) {
      TxType.transfer => l10n.typeTransfer,
      _ => tx.category?.name ?? l10n.noCategory,
    };
    final subtitle = [
      if (tx.type == TxType.transfer)
        '${walletName(tx.walletId) ?? ''} ${l10n.transferTo(walletName(tx.transferWalletId) ?? '')}'
      else
        tx.walletName ?? walletName(tx.walletId) ?? '',
      if (tx.note != null && tx.note!.isNotEmpty) tx.note!,
    ].where((s) => s.trim().isNotEmpty).join(' · ');

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CategoryAvatar(category: tx.category, type: tx.type),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
      trailing: NovaAmountText(
        tx.amount,
        kind: switch (tx.type) {
          TxType.income => AmountKind.income,
          TxType.expense => AmountKind.expense,
          TxType.transfer => AmountKind.neutral,
        },
        style: text.titleSmall,
      ),
      onTap: () => showTransactionForm(context, existing: tx),
    );
  }
}

// ───────────────────────────── Wallets

class WalletsTab extends ConsumerWidget {
  const WalletsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final text = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: () => ref.refresh(walletsProvider.future),
      child: switch (ref.watch(walletsProvider)) {
        AsyncData(:final value) when value.wallets.isEmpty => ListView(
          children: [
            NovaEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: l10n.noWalletsTitle,
              message: l10n.noWalletsBody,
              actionLabel: l10n.newWallet,
              onAction: () => showWalletForm(context),
            ),
          ],
        ),
        AsyncData(:final value) => ListView(
          padding: _listPadding,
          children: [
            NovaCard(
              variant: NovaCardVariant.aurora,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.totalBalance, style: text.bodyMedium!.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                  const SizedBox(height: NovaSpace.s),
                  for (final t in value.totals)
                    Text(
                      MoneyFormat.format(Money.parse(t.total, t.currency), locale),
                      style: text.headlineMedium!.copyWith(color: Colors.white),
                    ),
                ],
              ),
            ),
            const SizedBox(height: NovaSpace.l),
            for (final w in value.wallets.where((w) => !w.isArchived)) _WalletTile(w),
            if (value.wallets.any((w) => w.isArchived)) ...[
              Padding(
                padding: const EdgeInsets.only(top: NovaSpace.xl, bottom: NovaSpace.s),
                child: Text(l10n.archivedLabel, style: text.labelMedium!.copyWith(color: context.nova.textTertiary)),
              ),
              for (final w in value.wallets.where((w) => w.isArchived)) Opacity(opacity: 0.6, child: _WalletTile(w)),
            ],
          ],
        ),
        AsyncError(:final error) => ListView(
          children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(walletsProvider))],
        ),
        _ => _loading(),
      },
    );
  }
}

class _WalletTile extends ConsumerWidget {
  const _WalletTile(this.wallet);

  final Wallet wallet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: NovaBrand.indigo.withValues(alpha: 0.12),
        child: Icon(walletTypeIcon(wallet.type), color: NovaBrand.indigo),
      ),
      title: Text(wallet.name),
      subtitle: Text(
        [walletTypeLabel(l10n, wallet.type), if (!wallet.includeInTotal) '∑ ✕'].join(' · '),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: NovaAmountText(wallet.balance, style: Theme.of(context).textTheme.titleSmall),
      onTap: () => showWalletForm(context, existing: wallet),
    );
  }
}

// ───────────────────────────── Budgets

class BudgetsTab extends ConsumerWidget {
  const BudgetsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    return RefreshIndicator(
      onRefresh: () => ref.refresh(budgetsProvider.future),
      child: switch (ref.watch(budgetsProvider)) {
        AsyncData(:final value) when value.isEmpty => ListView(
          children: [
            NovaEmptyState(
              icon: Icons.pie_chart_outline_rounded,
              title: l10n.noBudgetsTitle,
              message: l10n.noBudgetsBody,
              actionLabel: l10n.newBudget,
              onAction: () => showBudgetForm(context),
            ),
          ],
        ),
        AsyncData(:final value) => ListView(
          padding: _listPadding,
          children: [
            for (final b in value)
              Padding(
                padding: const EdgeInsets.only(bottom: NovaSpace.m),
                child: BudgetCard(budget: b, category: categories.where((c) => c.id == b.categoryId).firstOrNull),
              ),
          ],
        ),
        AsyncError(:final error) => ListView(
          children: [NovaErrorState(error: error, onRetry: () => ref.invalidate(budgetsProvider))],
        ),
        _ => _loading(),
      },
    );
  }
}

class BudgetCard extends ConsumerWidget {
  const BudgetCard({super.key, required this.budget, this.category});

  final Budget budget;
  final Category? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final color = budget.exceeded ? c.error : (budget.warning ? c.warning : c.success);
    String fmt(Money m) => MoneyFormat.format(m, locale);

    return NovaCard(
      onTap: () => showBudgetForm(context, existing: budget),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryAvatar(category: category, size: 32),
              const SizedBox(width: NovaSpace.m),
              Expanded(child: Text(category?.name ?? l10n.budgetAllSpending, style: text.titleMedium)),
              Text('${budget.percent}%', style: text.labelLarge!.copyWith(color: color)),
            ],
          ),
          const SizedBox(height: NovaSpace.m),
          Semantics(
            value: '${budget.percent}%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(NovaRadius.full),
              child: LinearProgressIndicator(
                value: (budget.percent.clamp(0, 100)) / 100,
                minHeight: 8,
                color: color,
                backgroundColor: c.border,
              ),
            ),
          ),
          const SizedBox(height: NovaSpace.s),
          Row(
            children: [
              Expanded(child: Text(l10n.budgetSpentOf(fmt(budget.spent), fmt(budget.amount)), style: text.bodySmall)),
              Text(
                budget.exceeded ? l10n.budgetOverspent(fmt(budget.overspent)) : l10n.budgetRemaining(fmt(budget.remaining)),
                style: text.bodySmall!.copyWith(color: budget.exceeded ? c.error : null),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Debts

class DebtsTab extends ConsumerStatefulWidget {
  const DebtsTab({super.key});

  @override
  ConsumerState<DebtsTab> createState() => _DebtsTabState();
}

class _DebtsTabState extends ConsumerState<DebtsTab> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final debts = ref.watch(debtsProvider(_open));
    return RefreshIndicator(
      onRefresh: () => ref.refresh(debtsProvider(_open).future),
      child: ListView(
        padding: _listPadding,
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(l10n.debtOpen)),
              ButtonSegment(value: false, label: Text(l10n.debtPaid)),
            ],
            selected: {_open},
            onSelectionChanged: (s) => setState(() => _open = s.first),
          ),
          const SizedBox(height: NovaSpace.l),
          ...switch (debts) {
            AsyncData(:final value) when value.isEmpty => [
              NovaEmptyState(
                icon: Icons.handshake_outlined,
                title: l10n.noDebtsTitle,
                message: l10n.noDebtsBody,
                actionLabel: _open ? l10n.newDebt : null,
                onAction: _open ? () => showDebtForm(context) : null,
              ),
            ],
            AsyncData(:final value) => [
              for (final d in value)
                Padding(
                  padding: const EdgeInsets.only(bottom: NovaSpace.m),
                  child: DebtCard(d),
                ),
            ],
            AsyncError(:final error) => [NovaErrorState(error: error, onRetry: () => ref.invalidate(debtsProvider(_open)))],
            _ => [
              const Padding(
                padding: EdgeInsets.all(NovaSpace.x3),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ],
      ),
    );
  }
}

class DebtCard extends ConsumerWidget {
  const DebtCard(this.debt, {super.key});

  final Debt debt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final c = context.nova;
    final text = Theme.of(context).textTheme;
    final lent = debt.direction == DebtDirection.lent;
    final overdue = debt.isOpen && debt.dueDate != null && debt.dueDate!.isBefore(DateTime.now().subtract(const Duration(days: 1)));

    return NovaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(lent ? Icons.call_made_rounded : Icons.call_received_rounded, color: lent ? c.income : c.expense),
              const SizedBox(width: NovaSpace.s),
              Expanded(child: Text(debt.counterpartyName, style: text.titleMedium)),
              NovaAmountText(debt.amount, kind: lent ? AmountKind.income : AmountKind.expense, style: text.titleSmall),
            ],
          ),
          const SizedBox(height: NovaSpace.xs),
          Text(lent ? l10n.debtLent : l10n.debtBorrowed, style: text.bodySmall),
          const SizedBox(height: NovaSpace.m),
          ClipRRect(
            borderRadius: BorderRadius.circular(NovaRadius.full),
            child: LinearProgressIndicator(value: debt.percent / 100, minHeight: 6, color: NovaBrand.indigo, backgroundColor: c.border),
          ),
          const SizedBox(height: NovaSpace.s),
          Row(
            children: [
              Expanded(child: Text(l10n.debtRemaining(MoneyFormat.format(debt.remaining, locale)), style: text.bodySmall)),
              if (debt.dueDate != null)
                Text(
                  l10n.debtDue(DateFormat.yMMMd(locale.toLanguageTag()).format(debt.dueDate!)),
                  style: text.bodySmall!.copyWith(color: overdue ? c.error : null),
                ),
            ],
          ),
          if (debt.isOpen) ...[
            const SizedBox(height: NovaSpace.m),
            Align(
              alignment: Alignment.centerRight,
              child: NovaButton(
                label: l10n.recordPayment,
                size: NovaButtonSize.sm,
                variant: NovaButtonVariant.secondary,
                icon: Icons.add_rounded,
                onPressed: () => showDebtPaymentForm(context, debt),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
