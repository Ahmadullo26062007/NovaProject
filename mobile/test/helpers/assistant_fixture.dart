import 'fake_backend.dart';

Map<String, Object?> actionJson(
  String id, {
  String tool = 'create_transaction',
  String status = 'pending',
  String summary = 'Xarajat: 45 000 UZS · Oziq-ovqat · Naqd · 22.12.2026 13:00',
  Map<String, Object?> payload = const {'type': 'expense', 'amount': '45000.00', 'wallet_id': 'w-cash', 'category_id': 'c-food'},
}) => {
  'id': id,
  'conversation_id': 'conv-1',
  'message_id': 'm-2',
  'tool_name': tool,
  'status': status,
  'summary': summary,
  'payload': payload,
  'result': status == 'executed' ? {'type': 'transaction', 'id': 'tx-9'} : null,
  'expires_at': '2026-12-23T08:00:00Z',
  'decided_at': null,
  'executed_at': null,
  'created_at': '2026-12-22T08:00:00Z',
};

Map<String, Object?> messageJson(
  String id,
  String content, {
  String role = 'assistant',
  List<Map<String, Object?>> actions = const [],
  String at = '2026-12-22T08:00:00Z',
}) => {'id': id, 'conversation_id': 'conv-1', 'role': role, 'content': content, 'pending_actions': actions, 'created_at': at};

Map<String, Object?> sendOk(Map<String, Object?> message, {List<Map<String, Object?>> actions = const [], int used = 1, int? limit = 5}) =>
    ok({
      'message': message,
      'pending_actions': actions,
      'usage': {'used': used, 'limit': limit},
    });

/// Streamed turn: the reply word by word, then `done` with the same payload as [sendOk].
Map<String, Object?> streamOk(
  Map<String, Object?> message, {
  List<Map<String, Object?>> actions = const [],
  int used = 1,
  int? limit = 5,
  List<(String, Map<String, Object?>)> before = const [],
  Duration gap = Duration.zero,
}) => sse([
  ...before,
  for (final word in (message['content']! as String).split(RegExp(r'(?<= )'))) ('delta', {'text': word}),
  ('done', (sendOk(message, actions: actions, used: used, limit: limit)['data']! as Map).cast<String, Object?>()),
], gap: gap);

Map<String, Object?> streamError(String code, {int status = 503, Map<String, Object?> details = const {}}) => sse([
  ('error', {'code': code, 'message': code, 'status': status, 'details': details}),
]);

Map<String, Object?> page(List<Object?> items, {String? next}) => ok(items, {
  'pagination': {'next_cursor': next},
});

Map<String, Object?> usageOk({int used = 0, int? limit = 5}) =>
    ok({'date': '2026-12-22', 'used': used, 'limit': limit, 'remaining': limit == null ? null : limit - used});
