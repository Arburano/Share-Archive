import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/features/item/video_screen.dart';

void main() {
  test('speed labels', () {
    expect(formatSpeed(1), '1x');
    expect(formatSpeed(2), '2x');
    expect(formatSpeed(0.5), '0.5x');
    expect(formatSpeed(1.25), '1.25x');
  });
}
