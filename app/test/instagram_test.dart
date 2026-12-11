import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/downloaders/instagram.dart';
import 'package:share_archive/providers/secrets.dart';

void main() {
  test('shortcodes and media ids', () {
    expect(
      Instagram.shortcode(
        Uri.parse('https://www.instagram.com/p/Df7VyEPiCtL/'),
      ),
      'Df7VyEPiCtL',
    );
    expect(
      Instagram.shortcode(
        Uri.parse('https://instagram.com/reel/Df7VyEPiCtL?igsh=x'),
      ),
      'Df7VyEPiCtL',
    );
    expect(
      Instagram.shortcode(Uri.parse('https://www.instagram.com/stage.design/')),
      isNull,
    );
    expect(
      Instagram.shortcode(Uri.parse('https://example.com/p/abc/')),
      isNull,
    );
    expect(Instagram.mediaId('B'), BigInt.one);
    expect(Instagram.mediaId('BA'), BigInt.from(64));
    expect(Instagram.mediaId('_'), BigInt.from(63));
    expect(
      Instagram.infoUrl('BA').toString(),
      'https://www.instagram.com/api/v1/media/64/info/',
    );
  });

  test('cookies from a header, cookies.txt or a JSON export', () {
    const header = 'Cookie: sessionid=42%3Aabc; csrftoken=tok';
    expect(
      Instagram.normalizeCookies(header),
      'sessionid=42%3Aabc; csrftoken=tok',
    );
    const txt =
        '# Netscape HTTP Cookie File\n'
        '#HttpOnly_.instagram.com\tTRUE\t/\tTRUE\t0\tsessionid\t42%3Aabc\n'
        '.instagram.com\tTRUE\t/\tTRUE\t0\tcsrftoken\ttok\n'
        '.example.com\tTRUE\t/\tTRUE\t0\tother\tx\n';
    expect(
      Instagram.normalizeCookies(txt),
      'sessionid=42%3Aabc; csrftoken=tok',
    );
    const json =
        '[{"domain":".instagram.com","name":"sessionid","value":"42%3Aabc"},'
        '{"domain":".facebook.com","name":"c_user","value":"1"}]';
    expect(Instagram.normalizeCookies(json), 'sessionid=42%3Aabc');
    expect(Instagram.hasSession('csrftoken=tok'), isFalse);
    expect(Instagram.hasSession('csrftoken=tok; sessionid=1'), isTrue);
    expect(Instagram.cookieValue('a=1; csrftoken=tok', 'csrftoken'), 'tok');

    final file = Instagram.netscape(
      'sessionid=42%3Aabc; csrftoken=tok',
      now: DateTime.utc(2026),
    );
    expect(file, startsWith('# Netscape HTTP Cookie File\n'));
    expect(
      file,
      contains(
        '.instagram.com\tTRUE\t/\tTRUE\t1798761600\tsessionid\t42%3Aabc',
      ),
    );
    expect(
      Instagram.apiHeaders('sessionid=1; csrftoken=tok', 'X')['X-CSRFToken'],
      'tok',
    );
  });

  test('a carousel answer becomes all its pictures', () {
    final post = Instagram.parseInfo('Df7VyEPiCtL', {
      'items': [
        {
          'taken_at': 1764547200,
          'user': {'username': 'stage.design', 'full_name': 'Stage Design'},
          'caption': {'text': 'Light tunnel for the final round'},
          'carousel_media': [
            {
              'image_versions2': {
                'candidates': [
                  {'width': 320, 'url': 'https://cdn/1-small.jpg'},
                  {'width': 1080, 'url': 'https://cdn/1.jpg'},
                ],
              },
            },
            {
              'image_versions2': {
                'candidates': [
                  {'width': 1080, 'url': 'https://cdn/2.jpg'},
                ],
              },
              'video_versions': [
                {'url': 'https://cdn/2.mp4'},
              ],
            },
          ],
        },
      ],
    })!;
    expect(post.images, ['https://cdn/1.jpg', 'https://cdn/2.jpg']);
    expect(post.hasVideo, isTrue);
    expect(post.username, 'stage.design');
    expect(post.takenAt, DateTime.utc(2025, 12, 1));
    expect(
      Instagram.markdown(post),
      '# Instagram: stage.design\n\nInstagram · Stage Design\n\n'
      'Light tunnel for the final round',
    );
    expect(Instagram.parseInfo('x', {'items': <Object?>[]}), isNull);
  });

  test('the cookie store keeps one session per account', () async {
    final store = MemoryCookieStore();
    await store.write(Account.instagram, ' sessionid=1 ');
    expect(await store.read(Account.instagram), 'sessionid=1');
    await store.delete(Account.instagram);
    expect(await store.read(Account.instagram), isNull);
  });
}
