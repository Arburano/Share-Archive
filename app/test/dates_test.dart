import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/core/dates.dart';

void main() {
  final now = DateTime(2026, 12, 6, 15); // Sunday

  test('labels today, yesterday, then weekday names', () {
    expect(dayLabel(DateTime(2026, 12, 6, 0, 1), now), 'Today');
    expect(dayLabel(DateTime(2026, 12, 5, 23, 59), now), 'Yesterday');
    expect(dayLabel(DateTime(2026, 12, 3), now), 'Thursday');
    expect(dayLabel(DateTime(2026, 11, 30), now), 'Monday');
  });

  test('date label adds the year only for other years', () {
    expect(dateLabel(DateTime(2026, 12, 3), now), '3 Dec');
    expect(dateLabel(DateTime(2025, 1, 9), now), '9 Jan 2025');
  });

  test('formats sizes and times', () {
    expect(formatBytes(512), '512 B');
    expect(formatBytes(2048), '2 KB');
    expect(formatBytes(3 * 1024 * 1024 + 400000), '3.4 MB');
    expect(timeLabel(DateTime(2026, 1, 1, 7, 5)), '07:05');
  });
}
