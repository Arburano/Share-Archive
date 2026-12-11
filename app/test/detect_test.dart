import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/downloaders/detect.dart';

void main() {
  String platformOf(String url) => detectSource(Uri.parse(url)).platform;

  test('detects platforms from the ingestion table', () {
    expect(platformOf('https://www.youtube.com/watch?v=1'), 'youtube');
    expect(platformOf('https://youtu.be/1'), 'youtube');
    expect(platformOf('https://m.youtube.com/shorts/1'), 'youtube');
    expect(platformOf('https://vm.tiktok.com/ZM1/'), 'tiktok');
    expect(platformOf('https://www.instagram.com/reel/abc/'), 'instagram');
    expect(platformOf('https://pin.it/xyz'), 'pinterest');
    expect(platformOf('https://www.pinterest.co.uk/pin/1/'), 'pinterest');
    expect(platformOf('https://old.reddit.com/r/a/comments/1/x/'), 'reddit');
    expect(platformOf('https://x.com/a/status/1'), 'x');
    expect(platformOf('https://twitter.com/a/status/1'), 'x');
    expect(platformOf('https://t.me/channel/42'), 'telegram');
    expect(platformOf('https://chatgpt.com/share/abc'), 'ai_chat');
    expect(platformOf('https://claude.ai/share/abc'), 'ai_chat');
    expect(platformOf('https://example.com/post'), 'web');
  });

  test('instagram reels are videos, posts are posts', () {
    expect(
      detectSource(Uri.parse('https://instagram.com/reel/1')).kind,
      'video',
    );
    expect(detectSource(Uri.parse('https://instagram.com/p/1')).kind, 'post');
  });

  test('youtube community posts are posts read without yt-dlp', () {
    const post = 'https://youtube.com/post/UgkxABC?si=x';
    expect(detectSource(Uri.parse(post)).kind, 'post');
    expect(prefersYtDlp(Uri.parse(post)), isFalse);
    expect(
      prefersYtDlp(Uri.parse('https://m.youtube.com/@a/community?lb=Ugkx1')),
      isFalse,
    );
    expect(prefersYtDlp(Uri.parse('https://youtu.be/1')), isTrue);
    expect(detectSource(Uri.parse('https://youtu.be/1')).kind, 'video');
  });

  test('finds the first URL inside text without trailing punctuation', () {
    expect(
      firstUrl('look: https://example.com/a?b=1). nice').toString(),
      'https://example.com/a?b=1',
    );
    expect(firstUrl('no links here'), isNull);
    expect(isBareUrl('  https://example.com  '), isTrue);
    expect(isBareUrl('see https://example.com'), isFalse);
  });

  test('canonical URL drops tracking params and fragment', () {
    expect(
      canonicalizeUrl(
        Uri.parse('https://Example.com/a?utm_source=x&id=5&fbclid=1#top'),
      ).toString(),
      'https://example.com/a?id=5',
    );
    expect(
      canonicalizeUrl(Uri.parse('https://youtu.be/abc?si=xyz')).toString(),
      'https://youtu.be/abc',
    );
  });
}
