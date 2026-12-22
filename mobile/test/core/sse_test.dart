import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/network/sse.dart';

Stream<List<int>> _bytes(String text, int size) async* {
  final all = utf8.encode(text);
  for (var i = 0; i < all.length; i += size) {
    yield all.sublist(i, i + size > all.length ? all.length : i + size);
  }
}

void main() {
  const body =
      ': keep-alive\n\n'
      'event: delta\ndata: {"text":"Salom, o‘rtoq! 👋"}\n\n'
      'event: done\ndata: {"a":\ndata: 1}\n\n'
      'data: {"plain":true}\n\n'
      'event: tail\ndata: {"incomplete":true}';

  test('events survive any split of the bytes (inside lines and UTF-8 characters)', () async {
    for (final size in [1, 2, 3, 5, 64, 4096]) {
      final events = await parseSse(_bytes(body, size)).toList();
      expect(events.map((e) => e.event), ['delta', 'done', 'message'], reason: 'chunk size $size');
      expect(events[0].data, {'text': 'Salom, o‘rtoq! 👋'});
      expect(events[1].data, {'a': 1}, reason: 'multi-line data is joined');
      expect(events[2].data, {'plain': true});
    }
  });

  test('CRLF line endings', () async {
    final events = await parseSse(_bytes('event: x\r\ndata: {"k":"v"}\r\n\r\n', 3)).toList();
    expect(events.single.event, 'x');
    expect(events.single.data, {'k': 'v'});
  });
}
