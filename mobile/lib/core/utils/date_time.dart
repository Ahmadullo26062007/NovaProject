import 'package:intl/intl.dart';

/// Local wall-clock time with its UTC offset ("2026-12-21T09:05:07+05:00"),
/// so the server places it on the user's calendar day.
String isoWithOffset(DateTime t) {
  final offset = t.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final h = offset.inHours.abs().toString().padLeft(2, '0');
  final m = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
  return '${DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(t)}$sign$h:$m';
}
