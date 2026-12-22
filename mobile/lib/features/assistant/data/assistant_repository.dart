import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import 'assistant_models.dart';

final assistantRepositoryProvider = Provider<AssistantRepository>((ref) => AssistantRepository(ref.watch(apiClientProvider)));

/// Chat history, today's usage. The list reloads after every sent message.
final conversationsProvider = FutureProvider.autoDispose<List<Conversation>>(
  (ref) async => (await ref.watch(assistantRepositoryProvider).conversations()).items,
);

final aiUsageProvider = FutureProvider.autoDispose<AiUsage>((ref) => ref.watch(assistantRepositoryProvider).usage());

/// /ai/* endpoints. The app never talks to an LLM directly — the key and the tools live on the server.
class AssistantRepository {
  AssistantRepository(this._api);

  final ApiClient _api;

  /// One assistant turn may run several tool rounds on the server.
  static const sendTimeout = Duration(minutes: 3);

  Paged<T> _page<T>(ApiResult r, T Function(Map<String, Object?>) parse) {
    final pagination = r.meta['pagination'] is Map ? (r.meta['pagination']! as Map).cast<String, Object?>() : const <String, Object?>{};
    return Paged(r.list.map(parse).toList(), pagination['next_cursor'] as String?);
  }

  Future<Paged<Conversation>> conversations({String? cursor}) async =>
      _page(await _api.get('/ai/conversations', query: {'per_page': 50, 'cursor': ?cursor}), Conversation.fromJson);

  Future<Conversation> create() async => Conversation.fromJson((await _api.post('/ai/conversations', body: const <String, Object?>{})).map);

  Future<void> delete(String id) => _api.delete('/ai/conversations/$id');

  /// Newest first.
  Future<Paged<ChatMessage>> messages(String conversationId, {String? cursor}) async =>
      _page(await _api.get('/ai/conversations/$conversationId/messages', query: {'per_page': 30, 'cursor': ?cursor}), ChatMessage.fromJson);

  Future<SendResult> send(String conversationId, String content) async {
    final data = (await _api.post(
      '/ai/conversations/$conversationId/messages',
      body: {'content': content},
      receiveTimeout: sendTimeout,
    )).map;
    final message = (data['message']! as Map).cast<String, Object?>();
    return SendResult(
      ChatMessage.fromJson({...message, 'pending_actions': data['pending_actions']}),
      AiUsage.fromJson((data['usage'] as Map?)?.cast<String, Object?>() ?? const {}),
    );
  }

  /// Same turn as [send], streamed: text arrives while the model writes. Ends with [TurnDone];
  /// an `error` event is thrown as [ApiException], like [send] would. A stream that ends without
  /// either (connection lost) throws a network error — the turn may still have finished on the
  /// server, so the caller reloads the conversation instead of sending again.
  Stream<TurnEvent> sendStream(String conversationId, String content) async* {
    // The server closes the stream right after `done`/`error`; reading to the end (instead of
    // cancelling early) lets the connection finish cleanly.
    TurnDone? done;
    ApiException? failure;
    await for (final e in _api.postEvents(
      '/ai/conversations/$conversationId/messages/stream',
      body: {'content': content},
      receiveTimeout: sendTimeout,
    )) {
      if (done != null || failure != null) continue;
      switch (e.event) {
        case 'delta':
          yield TurnText(e.data['text'] as String? ?? '');
        case 'round':
          yield const TurnNewRound();
        case 'tool':
          yield TurnTool(e.data['name'] as String? ?? '');
        case 'done':
          final message = (e.data['message']! as Map).cast<String, Object?>();
          done = TurnDone(
            SendResult(
              ChatMessage.fromJson({...message, 'pending_actions': e.data['pending_actions']}),
              AiUsage.fromJson((e.data['usage'] as Map?)?.cast<String, Object?>() ?? const {}),
            ),
          );
          yield done;
        case 'error':
          final status = (e.data['status'] as num?)?.toInt();
          final code = e.data['code'] as String?;
          failure = ApiException(
            kind: ApiException.kindFor(status, code),
            code: code,
            message: e.data['message'] as String?,
            statusCode: status,
            details: (e.data['details'] as Map?)?.cast<String, Object?>() ?? const {},
          );
      }
    }
    if (failure != null) throw failure;
    if (done == null) throw const ApiException(kind: ApiErrorKind.network);
  }

  Future<PendingAction> confirm(String actionId, {Map<String, Object?> overrides = const {}}) async => PendingAction.fromJson(
    (await _api.post('/ai/pending-actions/$actionId/confirm', body: {if (overrides.isNotEmpty) 'payload_overrides': overrides})).map,
  );

  Future<PendingAction> reject(String actionId) async =>
      PendingAction.fromJson((await _api.post('/ai/pending-actions/$actionId/reject')).map);

  Future<PendingAction> action(String actionId) async => PendingAction.fromJson((await _api.get('/ai/pending-actions/$actionId')).map);

  Future<AiUsage> usage() async => AiUsage.fromJson((await _api.get('/ai/usage')).map);
}
