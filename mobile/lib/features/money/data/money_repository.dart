import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/utils/date_time.dart';
import 'money_models.dart';

final moneyRepositoryProvider = Provider<MoneyRepository>(
  (ref) => MoneyRepository(ref.watch(apiClientProvider), ref.watch(appDatabaseProvider), ref.watch(syncEngineProvider)),
);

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
    'occurred_at': isoWithOffset(occurredAt),
    'transfer_wallet_id': type == TxType.transfer ? transferWalletId : null,
    if (type == TxType.transfer && transferAmount != null) 'transfer_amount': transferAmount,
    'category_id': type == TxType.transfer ? null : categoryId,
    'note': (note?.trim().isEmpty ?? true) ? null : note!.trim(),
  };
}

class MoneyRepository {
  MoneyRepository(this._api, [this._db, this._sync]);

  final ApiClient _api;
  final AppDatabase? _db;
  final SyncEngine? _sync;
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
    try {
      final r = await _api.get('/transactions', query: {...filter.toQuery(), 'per_page': perPage, 'cursor': ?cursor});
      final pagination = r.meta['pagination'] is Map ? asJson(r.meta['pagination']) : const <String, Object?>{};
      return PageOf(r.list.map(Transaction.fromJson).toList(), nextCursor: pagination['next_cursor'] as String?);
    } on ApiException catch (e) {
      // Offline: the synced copy (first page only; search needs the server).
      if (e.kind != ApiErrorKind.network || _db == null || cursor != null || (filter.query?.trim().isNotEmpty ?? false)) rethrow;
      final cached = (await _db.records('transactions')).map((r) => asJson(jsonDecode(r.json))).map(Transaction.fromJson).where((t) {
        if (filter.type != null && t.type != filter.type) return false;
        if (filter.walletId != null && t.walletId != filter.walletId && t.transferWalletId != filter.walletId) return false;
        return filter.categoryId == null || t.categoryId == filter.categoryId;
      }).toList()..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      return PageOf(cached.take(perPage).toList());
    }
  }

  /// The client picks the id (UUID v7): a retried create returns the same record (idempotent).
  /// Offline, the create is queued and [SavedOffline] is thrown.
  Future<Transaction> createTransaction(TxInput input, {String? id}) {
    final recordId = id ?? _uuid.v7();
    final body = {'id': recordId, ...input.toJson()};
    return onlineOrQueue(
      _sync,
      () async => Transaction.fromJson((await _api.post('/transactions', body: body)).map),
      (sync) => sync.enqueue(entity: 'transactions', op: 'create', recordId: recordId, data: input.toJson()),
    );
  }

  Future<Transaction> updateTransaction(String id, TxInput input, {required int baseRevision, Transaction? before}) => onlineOrQueue(
    _sync,
    () async => Transaction.fromJson((await _api.patch('/transactions/$id', body: {...input.toJson(), 'base_revision': baseRevision})).map),
    (sync) => sync.enqueue(
      entity: 'transactions',
      op: 'update',
      recordId: id,
      data: input.toJson(),
      baseRevision: baseRevision,
      base: before?.syncBase(),
    ),
  );

  Future<void> deleteTransaction(String id, {required int baseRevision}) => onlineOrQueue(
    _sync,
    () => _api.delete('/transactions/$id', query: {'base_revision': baseRevision}),
    (sync) => sync.enqueue(entity: 'transactions', op: 'delete', recordId: id, baseRevision: baseRevision),
  );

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
