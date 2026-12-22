/// AI chat models (docs/API.md §2.8). Money in payloads stays a decimal string — never a double.
library;

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

class Conversation {
  const Conversation({required this.id, this.title, this.lastMessageAt});

  factory Conversation.fromJson(Map<String, Object?> j) =>
      Conversation(id: j['id']! as String, title: j['title'] as String?, lastMessageAt: _date(j['last_message_at']));

  final String id;
  final String? title;
  final DateTime? lastMessageAt;
}

enum ActionStatus {
  pending,
  executed,
  rejected,
  expired,
  failed;

  static ActionStatus parse(Object? v) => values.firstWhere((s) => s.name == v, orElse: () => ActionStatus.failed);
}

/// The kinds of change the assistant can propose (backend write tools).
enum ActionTool {
  createTransaction('create_transaction'),
  createTask('create_task'),
  completeTask('complete_task'),
  contributeToGoal('contribute_to_goal'),
  unknown('');

  const ActionTool(this.wire);

  final String wire;

  static ActionTool parse(Object? v) => values.firstWhere((t) => t.wire == v && t != unknown, orElse: () => ActionTool.unknown);

  /// The payload key the user may edit before confirming (sent as `payload_overrides`).
  String? get editableField => switch (this) {
    createTransaction || contributeToGoal => 'amount',
    createTask => 'title',
    _ => null,
  };
}

/// A change the assistant prepared; nothing happens until the user confirms it.
class PendingAction {
  const PendingAction({
    required this.id,
    required this.tool,
    required this.status,
    required this.summary,
    required this.payload,
    required this.expiresAt,
  });

  factory PendingAction.fromJson(Map<String, Object?> j) => PendingAction(
    id: j['id']! as String,
    tool: ActionTool.parse(j['tool_name']),
    status: ActionStatus.parse(j['status']),
    summary: j['summary'] as String? ?? '',
    payload: (j['payload'] as Map?)?.cast<String, Object?>() ?? const {},
    expiresAt: DateTime.parse(j['expires_at']! as String),
  );

  final String id;
  final ActionTool tool;
  final ActionStatus status;
  final String summary;
  final Map<String, Object?> payload;
  final DateTime expiresAt;

  bool get isPending => status == ActionStatus.pending;

  String? get editableValue {
    final field = tool.editableField;
    return field == null ? null : payload[field] as String?;
  }
}

class ChatMessage {
  const ChatMessage({required this.id, required this.isUser, required this.content, required this.createdAt, this.actions = const []});

  factory ChatMessage.fromJson(Map<String, Object?> j) => ChatMessage(
    id: j['id']! as String,
    isUser: j['role'] == 'user',
    content: j['content'] as String? ?? '',
    createdAt: DateTime.parse(j['created_at']! as String),
    actions: [for (final a in (j['pending_actions'] as List?) ?? const []) PendingAction.fromJson((a as Map).cast<String, Object?>())],
  );

  final String id;
  final bool isUser;
  final String content;
  final DateTime createdAt;
  final List<PendingAction> actions;

  ChatMessage withAction(PendingAction action) => ChatMessage(
    id: id,
    isUser: isUser,
    content: content,
    createdAt: createdAt,
    actions: [for (final a in actions) a.id == action.id ? action : a],
  );
}

/// Today's AI messages; [limit] null = unlimited plan.
class AiUsage {
  const AiUsage({required this.used, this.limit});

  factory AiUsage.fromJson(Map<String, Object?> j) =>
      AiUsage(used: (j['used'] as num?)?.toInt() ?? 0, limit: (j['limit'] as num?)?.toInt());

  final int used;
  final int? limit;

  int? get remaining => limit == null ? null : (limit! - used).clamp(0, limit!);
  bool get exhausted => limit != null && used >= limit!;
}

class SendResult {
  const SendResult(this.reply, this.usage);

  final ChatMessage reply;
  final AiUsage usage;
}

class Paged<T> {
  const Paged(this.items, this.nextCursor);

  final List<T> items;
  final String? nextCursor;
}

/// What a streamed assistant turn reports (POST …/messages/stream).
sealed class TurnEvent {
  const TurnEvent();
}

/// A piece of the reply being written.
class TurnText extends TurnEvent {
  const TurnText(this.text);

  final String text;
}

/// The model is using a tool (reading data, preparing an action to confirm).
class TurnTool extends TurnEvent {
  const TurnTool(this.name);

  final String name;
}

/// A new model round after tools: the reply so far was a preamble and starts over.
class TurnNewRound extends TurnEvent {
  const TurnNewRound();
}

/// The saved reply with its confirmation cards, and today's usage.
class TurnDone extends TurnEvent {
  const TurnDone(this.result);

  final SendResult result;
}
