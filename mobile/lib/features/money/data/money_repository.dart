import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers.dart';
import 'money_models.dart';

final moneyRepositoryProvider = Provider<MoneyRepository>((ref) => MoneyRepository(ref.watch(apiClientProvider)));

/// Filters for GET /transactions.
class TxFilter {
  const TxFilter({this.type, this.walletId, this.categoryId, this.query});

  final TxType? type;
  final String? walletId;
  final String? categoryId;
  final String? query;

  TxFilter copyWith({TxType? Function()? type, String? Function()? walletId, String? Function()? query}) => TxFilter(
    type: type == null ? this.type : type(),
    walletId: walletId == null ? this.walletId : walletId(),
    categoryId: categoryId,
    query: query == null ? this.query : query(),
  );

  Map<String, Object?> toQuery() => {
    'type': ?type?.name,
    'wallet_id': ?walletId,
    'category_id': ?categoryId,
    if (query != null && query!.trim().isNotEmpty) 'q': query!.trim(),
  };

  @override
  bool operator ==(Object other) =>
      other is TxFilter && other.type == type && other.walletId == walletId && other.categoryId == categoryId && other.query == query;

  @override
  int get hashCode => Object.hash(type, walletId, categoryId, query);
}

/// Values for creating/updating a transaction. Amounts are decimal strings (never numbers).
class TxInput {
  const TxInput({
    required this.type,
    required this.walletId,
    required this.amount,
    required this.occurredAt,
    this.transferWalletId,
    this.transferAmount,
    this.categoryId,
    this.note,
  });

  final TxType type;
  final String walletId;
  final String amount;
  final DateTime occurredAt;
  final String? transferWalletId;
  final String? transferAmount;
  final String? categoryId;
  final String? note;

  Map<String, Object?> toJson() => {
    'type': type.name,
    'wallet_id': walletId,
    'amount': amount,
    // Local wall-clock time with offset, so the server books it on the right day.
    'occurred_at': _iso(occurredAt),
    'transfer_wallet_id': type == TxType.transfer ? transferWalletId : null,
    if (type == TxType.transfer && transferAmount != null) 'transfer_amount': transferAmount,
    'category_id': type == TxType.transfer ? null : categoryId,
    'note': (note?.trim().isEmpty ?? true) ? null : note!.trim(),
  };

  static String _iso(DateTime t) {
    final offset = t.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final h = offset.inHours.abs().toString().padLeft(2, '0');
    final m = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return '${DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(t)}$sign$h:$m';
  }
}

class MoneyRepository {
  MoneyRepository(this._api);

  final ApiClient _api;
  static const _uuid = Uuid();

  static String _day(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  // ---- wallets
  Future<(List<Wallet>, List<({String currency, String total})>)> wallets({bool includeArchived = true}) async {
    final r = await _api.get('/wallets', query: {if (includeArchived) 'include_archived': 1});
    final totals = ((r.meta['totals'] as List?) ?? const [])
        .map(asJson)
        .map((t) => (currency: t['currency']! as String, total: t['total']! as String))
        .toList();
    return (r.list.map(Wallet.fromJson).toList(), totals);
  }

  Future<Wallet> saveWallet({
    String? id,
    required String name,
    required WalletType type,
    String? currency,
    String? initialBalance,
    bool? includeInTotal,
    bool? isArchived,
  }) async {
    final body = {
      'name': name.trim(),
      'type': type.name,
      'currency': ?currency,
      'initial_balance': ?initialBalance,
      'include_in_total': ?includeInTotal,
      'is_archived': ?isArchived,
    };
    final r = id == null ? await _api.post('/wallets', body: {'id': _uuid.v7(), ...body}) : await _api.patch('/wallets/$id', body: body);
    return Wallet.fromJson(r.map);
  }

  Future<void> deleteWallet(String id) => _api.delete('/wallets/$id');

  // ---- categories
  Future<List<Category>> categories() async =>
      (await _api.get('/categories', query: {'per_page': 100})).list.map(Category.fromJson).toList();

  Future<Category> createCategory({required String type, required String name}) async =>
      Category.fromJson((await _api.post('/categories', body: {'id': _uuid.v7(), 'type': type, 'name': name.trim()})).map);

  // ---- transactions
  Future<PageOf<Transaction>> transactions(TxFilter filter, {String? cursor, int perPage = 30}) async {
    final r = await _api.get('/transactions', query: {...filter.toQuery(), 'per_page': perPage, 'cursor': ?cursor});
    final pagination = r.meta['pagination'] is Map ? asJson(r.meta['pagination']) : const <String, Object?>{};
    return PageOf(r.list.map(Transaction.fromJson).toList(), nextCursor: pagination['next_cursor'] as String?);
  }

  /// The client picks the id (UUID v7): a retried create returns the same record (idempotent).
  Future<Transaction> createTransaction(TxInput input, {String? id}) async =>
      Transaction.fromJson((await _api.post('/transactions', body: {'id': id ?? _uuid.v7(), ...input.toJson()})).map);

  Future<Transaction> updateTransaction(String id, TxInput input, {required int baseRevision}) async =>
      Transaction.fromJson((await _api.patch('/transactions/$id', body: {...input.toJson(), 'base_revision': baseRevision})).map);

  Future<void> deleteTransaction(String id, {required int baseRevision}) =>
      _api.delete('/transactions/$id', query: {'base_revision': baseRevision});

  // ---- budgets
  Future<List<Budget>> budgets() async => (await _api.get('/budgets')).list.map(Budget.fromJson).toList();

  Future<void> saveBudget({String? id, String? categoryId, required String amount}) => id == null
      ? _api.post('/budgets', body: {'id': _uuid.v7(), 'category_id': categoryId, 'amount': amount})
      : _api.patch('/budgets/$id', body: {'amount': amount});

  Future<void> deleteBudget(String id) => _api.delete('/budgets/$id');

  // ---- debts
  Future<List<Debt>> debts({bool open = true}) async =>
      (await _api.get('/debts', query: {'filter[status]': open ? 'open' : 'paid', 'per_page': 100})).list.map(Debt.fromJson).toList();

  Future<Debt> debt(String id) async => Debt.fromJson((await _api.get('/debts/$id')).map);

  Future<void> createDebt({
    required DebtDirection direction,
    required String name,
    required String amount,
    DateTime? dueDate,
    String? walletId,
    String? note,
  }) => _api.post(
    '/debts',
    body: {
      'id': _uuid.v7(),
      'direction': direction.name,
      'counterparty_name': name.trim(),
      'amount': amount,
      if (dueDate != null) 'due_date': _day(dueDate),
      'wallet_id': ?walletId,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    },
  );

  Future<void> addDebtPayment(String debtId, {required String amount, String? walletId}) =>
      _api.post('/debts/$debtId/payments', body: {'id': _uuid.v7(), 'amount': amount, 'wallet_id': ?walletId});

  Future<void> deleteDebt(String id) => _api.delete('/debts/$id');

  // ---- analytics
  Future<MonthTotals> monthTotals(DateTime month) async {
    final from = DateTime(month.year, month.month);
    final to = DateTime(month.year, month.month + 1, 0);
    return MonthTotals.fromJson((await _api.get('/analytics/summary', query: {'from': _day(from), 'to': _day(to)})).map);
  }
}
