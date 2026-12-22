import 'dart:async';
import 'dart:convert';

/// One server-sent event: `event: <name>` + `data: <json>`.
class SseEvent {
  const SseEvent(this.event, this.data);

  final String event;
  final Map<String, Object?> data;

  @override
  String toString() => 'SseEvent($event, $data)';
}

/// Parses a text/event-stream body. Bytes may be split anywhere (inside a UTF-8 character or a
/// line); events are emitted only when their blank-line terminator has arrived. Comment lines
/// (`:`) and events without JSON data are skipped.
Stream<SseEvent> parseSse(Stream<List<int>> bytes) async* {
  var event = 'message';
  final data = StringBuffer();
  await for (final line in bytes.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.isEmpty) {
      if (data.isNotEmpty) {
        final decoded = jsonDecode(data.toString());
        if (decoded is Map) yield SseEvent(event, decoded.cast<String, Object?>());
      }
      event = 'message';
      data.clear();
    } else if (line.startsWith(':')) {
      continue;
    } else if (line.startsWith('event:')) {
      event = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      if (data.isNotEmpty) data.write('\n');
      data.write(line.substring(5).trimLeft());
    }
  }
}
