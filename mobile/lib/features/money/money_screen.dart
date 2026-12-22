import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/router/routes.dart';
import 'presentation/budget_form.dart';
import 'presentation/debt_forms.dart';
import 'presentation/money_tabs.dart';
import 'presentation/transaction_form.dart';
import 'presentation/wallet_form.dart';

/// Money: transactions · wallets · budgets · debts. The add button follows the open tab.
class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 4, vsync: this)..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _add() => switch (_tabs.index) {
    0 => showTransactionForm(context),
    1 => showWalletForm(context),
    2 => showBudgetForm(context),
    _ => showDebtForm(context),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navMoney),
        actions: [
          IconButton(
            tooltip: l10n.recurringTitle,
            icon: const Icon(Icons.event_repeat_rounded),
            onPressed: () => context.push(Routes.recurring),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: l10n.tabTransactions),
            Tab(text: l10n.tabWallets),
            Tab(text: l10n.tabBudgets),
            Tab(text: l10n.tabDebts),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'money-add',
        onPressed: _add,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.add),
      ),
      body: TabBarView(controller: _tabs, children: const [TransactionsTab(), WalletsTab(), BudgetsTab(), DebtsTab()]),
    );
  }
}
