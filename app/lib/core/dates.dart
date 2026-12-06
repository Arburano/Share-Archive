/// Date helpers for grouping and labelling items. All storage is UTC;
/// these helpers work on local time for display only.
library;

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Local calendar day of [t] (time stripped).
DateTime dayOf(DateTime t) {
  final l = t.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// Big label of a feed section: "Today", "Yesterday", otherwise the weekday.
String dayLabel(DateTime day, DateTime now) {
  final diff = dayOf(now).difference(dayOf(day)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return _weekdays[dayOf(day).weekday - 1];
}

/// Small date next to the label: "6 Dec", or "6 Dec 2025" for other years.
String dateLabel(DateTime day, DateTime now) {
  final d = dayOf(day);
  final base = '${d.day} ${_months[d.month - 1]}';
  return d.year == now.toLocal().year ? base : '$base ${d.year}';
}

/// "14:05" in local time.
String timeLabel(DateTime t) {
  final l = t.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(l.hour)}:${two(l.minute)}';
}

/// Short weekday letter for charts: "M", "T", …
String weekdayInitial(DateTime day) => _weekdays[day.weekday - 1][0];

/// Human file size: "820 KB", "3.4 MB".
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}
