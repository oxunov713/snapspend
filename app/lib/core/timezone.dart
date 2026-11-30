import 'package:flutter_timezone/flutter_timezone.dart';

String? _cached;

/// The phone's IANA timezone, e.g. "Asia/Tashkent". The server needs it to know
/// where a month starts for this user.
Future<String> deviceTimezone() async {
  if (_cached != null) return _cached!;
  try {
    _cached = (await FlutterTimezone.getLocalTimezone()).identifier;
  } catch (_) {
    _cached = 'UTC';
  }
  return _cached!;
}
