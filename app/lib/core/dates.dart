/// Date helpers for grouping and labelling items. All storage is UTC;
/// these helpers work on local time for display only.
library;

import 'package:intl/intl.dart';

/// Local calendar day of [t] (time stripped).
DateTime dayOf(DateTime t) {
  final l = t.toLocal();
  return DateTime(l.year, l.month, l.day);
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Big label of a feed section: [today], [yesterday], otherwise the weekday
/// in [locale] ("Thursday", "Четвер").
String dayLabel(
  DateTime day,
  DateTime now, {
  String locale = 'en',
  String today = 'Today',
  String yesterday = 'Yesterday',
}) {
  final diff = dayOf(now).difference(dayOf(day)).inDays;
  if (diff == 0) return today;
  if (diff == 1) return yesterday;
  return _capitalize(DateFormat.EEEE(locale).format(dayOf(day)));
}

/// Small date next to the label: "6 Dec", or "6 Dec 2025" for other years.
String dateLabel(DateTime day, DateTime now, {String locale = 'en'}) {
  final d = dayOf(day);
  final pattern = d.year == now.toLocal().year ? 'd MMM' : 'd MMM y';
  return DateFormat(pattern, locale).format(d);
}

/// Month title for the calendar: "December 2026", "Грудень 2026".
String monthLabel(DateTime month, {String locale = 'en'}) =>
    _capitalize(DateFormat('LLLL y', locale).format(month));

/// "14:05" in local time.
String timeLabel(DateTime t) {
  final l = t.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(l.hour)}:${two(l.minute)}';
}

/// Narrow weekday for charts and the calendar: "M", "T", … / "П", "В", …
String weekdayInitial(DateTime day, {String locale = 'en'}) =>
    _capitalize(DateFormat.EEEEE(locale).format(day));

/// Human file size: "820 KB", "3.4 MB".
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}
