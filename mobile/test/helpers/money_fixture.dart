/// Minimal but realistic Money API payloads for widget tests.
Map<String, Object?> walletJson(
  String id,
  String name,
  String balance, {
  String currency = 'UZS',
  String type = 'card',
  bool archived = false,
}) => {
  'id': id,
  'name': name,
  'type': type,
  'currency': currency,
  'balance': balance,
  'initial_balance': '0.00',
  'include_in_total': true,
  'is_archived': archived,
  'color': null,
  'icon': null,
  'sort_order': 0,
  'revision': 1,
};

Map<String, Object?> categoryJson(String id, String name, {String type = 'expense', String icon = 'basket', String color = '#F97316'}) => {
  'id': id,
  'type': type,
  'name': name,
  'icon': icon,
  'color': color,
  'is_archived': false,
};

Map<String, Object?> txJson(
  String id, {
  String type = 'expense',
  String wallet = 'w1',
  String? transferWallet,
  Map<String, Object?>? category,
  String amount = '50000.00',
  String occurredAt = '2026-12-21T07:30:00Z',
  String? note,
  String source = 'manual',
  int revision = 3,
}) => {
  'id': id,
  'type': type,
  'wallet_id': wallet,
  'transfer_wallet_id': transferWallet,
  'category_id': category?['id'],
  'amount': amount,
  'transfer_amount': transferWallet == null ? null : amount,
  'currency': 'UZS',
  'occurred_at': occurredAt,
  'note': note,
  'goal_id': null,
  'source': source,
  'category': category,
  'revision': revision,
};

Map<String, Object?> ok(Object? data, [Map<String, Object?> meta = const {}]) => {'success': true, 'data': data, 'meta': meta};

Map<String, Object?> emptyMoneyRoute(String path) => switch (path) {
  '/wallets' => ok(<Object>[], {'totals': <Object>[]}),
  '/analytics/summary' => ok({'currency': 'UZS', 'income': '0.00', 'expense': '0.00', 'net': '0.00'}),
  _ => ok(<Object>[], {
    'pagination': {'next_cursor': null, 'has_more': false},
  }),
};
