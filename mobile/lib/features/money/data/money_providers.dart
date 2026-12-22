import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/dashboard_controller.dart';
import 'money_models.dart';
import 'money_repository.dart';

typedef WalletsData = ({List<Wallet> wallets, List<({String currency, String total})> totals});

final walletsProvider = FutureProvider.autoDispose<WalletsData>((ref) async {
  final (wallets, totals) = await ref.watch(moneyRepositoryProvider).wallets();
  return (wallets: wallets, totals: totals);
});

/// Categories rarely change: kept for the session, refreshed after a create.
final categoriesProvider = FutureProvider<List<Category>>((ref) => ref.watch(moneyRepositoryProvider).categories());

final budgetsProvider = FutureProvider.autoDispose<List<Budget>>((ref) => ref.watch(moneyRepositoryProvider).budgets());

final debtsProvider = FutureProvider.autoDispose.family<List<Debt>, bool>(
  (ref, open) => ref.watch(moneyRepositoryProvider).debts(open: open),
);

final monthTotalsProvider = FutureProvider.autoDispose<MonthTotals>((ref) => ref.watch(moneyRepositoryProvider).monthTotals(clock.now()));

/// After any money write: everything that shows balances or totals reloads.
void invalidateMoney(WidgetRef ref) {
  ref
    ..invalidate(walletsProvider)
    ..invalidate(budgetsProvider)
    ..invalidate(debtsProvider)
    ..invalidate(monthTotalsProvider)
    ..invalidate(transactionsProvider)
    ..invalidate(dashboardProvider);
}

class TransactionsState {
  const TransactionsState({required this.filter, this.items = const [], this.nextCursor, this.loadingMore = false, this.loadMoreError});

  final TxFilter filter;
  final List<Transaction> items;
  final String? nextCursor;
  final bool loadingMore;
  final Object? loadMoreError;

  bool get hasMore => nextCursor != null;

  TransactionsState copyWith({
    List<Transaction>? items,
    String? Function()? nextCursor,
    bool? loadingMore,
    Object? Function()? loadMoreError,
  }) => TransactionsState(
    filter: filter,
    items: items ?? this.items,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreError: loadMoreError == null ? this.loadMoreError : loadMoreError(),
  );
}

final transactionFilterProvider = NotifierProvider<TransactionFilter, TxFilter>(TransactionFilter.new);

class TransactionFilter extends Notifier<TxFilter> {
  @override
  TxFilter build() => const TxFilter();

  void set(TxFilter value) => state = value;
}

final transactionsProvider = AsyncNotifierProvider.autoDispose<TransactionsController, TransactionsState>(TransactionsController.new);

/// Infinite list: first page on build, more pages on demand (cursor pagination).
class TransactionsController extends AsyncNotifier<TransactionsState> {
  @override
  Future<TransactionsState> build() async {
    final filter = ref.watch(transactionFilterProvider);
    final page = await ref.watch(moneyRepositoryProvider).transactions(filter);
    return TransactionsState(filter: filter, items: page.items, nextCursor: page.nextCursor);
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true, loadMoreError: () => null));
    try {
      final page = await ref.read(moneyRepositoryProvider).transactions(current.filter, cursor: current.nextCursor);
      // Ignore a page that arrives after the filter changed.
      if (state.value?.filter != current.filter) return;
      state = AsyncData(current.copyWith(items: [...current.items, ...page.items], nextCursor: () => page.nextCursor, loadingMore: false));
    } catch (e) {
      state = AsyncData(current.copyWith(loadingMore: false, loadMoreError: () => e));
    }
  }
}
