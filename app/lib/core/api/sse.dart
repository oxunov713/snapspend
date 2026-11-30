import 'dart:async';
import 'dart:convert';

class SseEvent {
  const SseEvent(this.event, this.data);

  final String event;
  final Map<String, dynamic> data;
}

/// Turns a raw byte stream of Server-Sent Events into events.
/// An event is "event: name" + "data: {...}" lines, ended by a blank line.
Stream<SseEvent> parseSse(Stream<List<int>> bytes) async* {
  var event = 'message';
  final data = StringBuffer();

  await for (final line in bytes.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.isEmpty) {
      if (data.isNotEmpty) {
        final decoded = jsonDecode(data.toString());
        yield SseEvent(event, decoded is Map<String, dynamic> ? decoded : <String, dynamic>{});
      }
      event = 'message';
      data.clear();
      continue;
    }
    if (line.startsWith('event:')) {
      event = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      data.write(line.substring(5).trim());
    }
  }
}
