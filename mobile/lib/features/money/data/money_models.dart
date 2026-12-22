import 'package:decimal/decimal.dart';

import '../../../core/money/money.dart';

typedef Json = Map<String, Object?>;

Json asJson(Object? v) => (v as Map).cast<String, Object?>();

Money _money(Json j, String key, String currency) => Money.parse(j[key]! as String, currency);

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

/// One page of a cursor-paginated list (docs/API.md §1.6).
class PageOf<T> {
  const PageOf(this.items, {this.nextCursor});

  final List<T> items;
  final String? nextCursor;

  bool get hasMore => nextCursor != null;
}

enum WalletType { cash, card, bank, savings, other }

class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.initialBalance,
    required this.includeInTotal,
    required this.isArchived,
    this.color,
    required this.revision,
  });

  factory Wallet.fromJson(Json j) {
    final c = j['currency']! as String;
    return Wallet(
      id: j['id']! as String,
      name: j['name']! as String,
      type: WalletType.values.asNameMap()[j['type']] ?? WalletType.other,
      balance: _money(j, 'balance', c),
      initialBalance: _money(j, 'initial_balance', c),
      includeInTotal: (j['include_in_total'] as bool?) ?? true,
      isArchived: (j['is_archived'] as bool?) ?? false,
      color: j['color'] as String?,
      revision: (j['revision'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String name;
  final WalletType type;
  final Money balance;
  final Money initialBalance;
  final bool includeInTotal;
  final bool isArchived;
  final String? color;
  final int revision;

  String get currency => balance.currency;
}

class Category {
  const Category({required this.id, required this.type, required this.name, this.icon, this.color, this.isArchived = false});

  factory Category.fromJson(Json j) => Category(
    id: j['id']! as String,
    type: j['type']! as String,
    name: j['name']! as String,
    icon: j['icon'] as String?,
    color: j['color'] as String?,
    isArchived: (j['is_archived'] as bool?) ?? false,
  );

  final String id;
  final String type;
  final String name;
  final String? icon;
  final String? color;
  final bool isArchived;
}

enum TxType { expense, income, transfer }

class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.walletId,
    this.transferWalletId,
    this.categoryId,
    required this.amount,
    this.transferAmount,
    required this.occurredAt,
    this.note,
    required this.source,
    this.category,
    this.walletName,
    required this.revision,
  });

  factory Transaction.fromJson(Json j) {
    final c = j['currency']! as String;
    final wallet = j['wallet'] is Map ? asJson(j['wallet']) : null;
    return Transaction(
      id: j['id']! as String,
      type: TxType.values.byName(j['type']! as String),
      walletId: j['wallet_id']! as String,
      transferWalletId: j['transfer_wallet_id'] as String?,
      categoryId: j['category_id'] as String?,
      amount: _money(j, 'amount', c),
      // The receiving wallet's currency is not in the payload; shown only when equal-currency.
      transferAmount: j['transfer_amount'] == null ? null : Money.parse(j['transfer_amount']! as String, c),
      occurredAt: DateTime.parse(j['occurred_at']! as String),
      note: j['note'] as String?,
      source: (j['source'] as String?) ?? 'manual',
      category: j['category'] is Map ? Category.fromJson(asJson(j['category'])) : null,
      walletName: wallet?['name'] as String?,
      revision: (j['revision'] as num?)?.toInt() ?? 0,
    );
  }

  /// The editable fields as the API returned them (start of an offline edit, §8.3).
  Map<String, Object?> syncBase() => {
    'type': type.name,
    'wallet_id': walletId,
    'amount': amount.toApi(),
    'occurred_at': occurredAt.toUtc().toIso8601String(),
    'transfer_wallet_id': transferWalletId,
    'transfer_amount': transferAmount?.toApi(),
    'category_id': categoryId,
    'note': note,
  };

  final String id;
  final TxType type;
  final String walletId;
  final String? transferWalletId;
  final String? categoryId;
  final Money amount;
  final Money? transferAmount;
  final DateTime occurredAt;
  final String? note;
  final String source;
  final Category? category;
  final String? walletName;
  final int revision;

  /// Created by a debt or its payment: edited through the debt, not directly (server answers 409).
  bool get managedByDebt => source == 'debt';
}

class Budget {
  const Budget({
    required this.id,
    this.categoryId,
    required this.amount,
    required this.spent,
    required this.remaining,
    required this.overspent,
    required this.percent,
    required this.alertThresholds,
  });

  factory Budget.fromJson(Json j) {
    final c = j['currency']! as String;
    return Budget(
      id: j['id']! as String,
      categoryId: j['category_id'] as String?,
      amount: _money(j, 'amount', c),
      spent: _money(j, 'spent', c),
      remaining: _money(j, 'remaining', c),
      overspent: _money(j, 'overspent', c),
      percent: (j['percent']! as num).toInt(),
      alertThresholds: ((j['alert_thresholds'] as List?) ?? const [80, 100]).map((e) => (e as num).toInt()).toList(),
    );
  }

  final String id;
  final String? categoryId;
  final Money amount;
  final Money spent;
  final Money remaining;
  final Money overspent;
  final int percent;
  final List<int> alertThresholds;

  bool get exceeded => percent >= 100;

  bool get warning => !exceeded && alertThresholds.isNotEmpty && percent >= alertThresholds.reduce((a, b) => a < b ? a : b);
}

enum DebtDirection { lent, borrowed }

class DebtPayment {
  const DebtPayment({required this.id, required this.amount, required this.paidAt, this.walletId});

  factory DebtPayment.fromJson(Json j, String currency) => DebtPayment(
    id: j['id']! as String,
    amount: _money(j, 'amount', currency),
    paidAt: DateTime.parse(j['paid_at']! as String),
    walletId: j['wallet_id'] as String?,
  );

  final String id;
  final Money amount;
  final DateTime paidAt;
  final String? walletId;
}

class Debt {
  const Debt({
    required this.id,
    required this.direction,
    required this.counterpartyName,
    required this.amount,
    required this.paid,
    required this.remaining,
    required this.status,
    this.issuedAt,
    this.dueDate,
    this.note,
    this.payments = const [],
  });

  factory Debt.fromJson(Json j) {
    final c = j['currency']! as String;
    return Debt(
      id: j['id']! as String,
      direction: DebtDirection.values.byName(j['direction']! as String),
      counterpartyName: j['counterparty_name']! as String,
      amount: _money(j, 'amount', c),
      paid: _money(j, 'paid', c),
      remaining: _money(j, 'remaining', c),
      status: j['status']! as String,
      issuedAt: _date(j['issued_at']),
      dueDate: _date(j['due_date']),
      note: j['note'] as String?,
      payments: j['payments'] is List ? (j['payments']! as List).map((p) => DebtPayment.fromJson(asJson(p), c)).toList() : const [],
    );
  }

  final String id;
  final DebtDirection direction;
  final String counterpartyName;
  final Money amount;
  final Money paid;
  final Money remaining;
  final String status;
  final DateTime? issuedAt;
  final DateTime? dueDate;
  final String? note;
  final List<DebtPayment> payments;

  bool get isOpen => status == 'open';

  /// Paid share in whole percent (integer math).
  int get percent => amount.isZero ? 0 : ((paid.amount * Decimal.fromInt(100)) ~/ amount.amount).toInt();
}

class MonthTotals {
  const MonthTotals({required this.income, required this.expense, required this.net});

  factory MonthTotals.fromJson(Json j) {
    final c = j['currency']! as String;
    return MonthTotals(income: _money(j, 'income', c), expense: _money(j, 'expense', c), net: _money(j, 'net', c));
  }

  final Money income;
  final Money expense;
  final Money net;
}
