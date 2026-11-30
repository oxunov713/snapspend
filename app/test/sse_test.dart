import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:snapspend/core/api/sse.dart';

void main() {
  test('parses events split across network chunks', () async {
    const raw = 'event: tool\ndata: {"name":"get_spending_summary","expense_count":37}\n\n'
        'event: delta\ndata: {"text":"You spent "}\n\n'
        'event: delta\ndata: {"text":"2 567 000 UZS"}\n\n'
        'event: done\ndata: {}\n\n';
    final bytes = utf8.encode(raw);
    // cut the stream at awkward places, like a real network would
    final chunks = [bytes.sublist(0, 7), bytes.sublist(7, 60), bytes.sublist(60, 61), bytes.sublist(61)];

    final events = await parseSse(Stream.fromIterable(chunks)).toList();

    expect(events.map((e) => e.event), ['tool', 'delta', 'delta', 'done']);
    expect(events[0].data['expense_count'], 37);
    expect(events.where((e) => e.event == 'delta').map((e) => e.data['text']).join(), 'You spent 2 567 000 UZS');
  });

  test('handles CRLF line endings and multibyte text', () async {
    final bytes = utf8.encode('event: delta\r\ndata: {"text":"Ovqatga 941 000 so‘m ketdi"}\r\n\r\n');
    final events = await parseSse(Stream.fromIterable([bytes.sublist(0, 30), bytes.sublist(30)])).toList();
    expect(events.single.data['text'], 'Ovqatga 941 000 so‘m ketdi');
  });
}
