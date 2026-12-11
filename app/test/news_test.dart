import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/features/news/news_state.dart';
import 'package:share_archive/pipeline/digest.dart';
import 'package:share_archive/providers/feeds/feed_reader.dart';
import 'package:share_archive/providers/llm.dart';
import 'package:share_archive/vault/vault.dart';

String _fixture(String name) =>
    File('test/fixtures/feeds/$name').readAsStringSync();

class _Llm implements Llm {
  String? prompt;

  @override
  String get model => 'fake';

  @override
  Future<Map<String, Object?>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
  }) async {
    this.prompt = prompt;
    return {
      'headline': 'Flutter 4 is out.',
      'sections': [
        {
          'title': 'Dev',
          'points': [
            {
              'text': 'Flutter 4 ships faster builds.',
              'refs': [1, 2, 7],
            },
          ],
        },
        {'title': 'Empty', 'points': <Object?>[]},
      ],
    };
  }
}

void main() {
  test('RSS: entity-decoded title, plain description, RFC 822 date', () {
    final e = HttpFeedReader.parseXmlFeed(_fixture('rss.xml'), 'src');
    expect(e, hasLength(1));
    expect(e.single.title, 'Flutter 4 & Dart 4 released');
    expect(e.single.summary, 'The new release brings faster builds.');
    expect(e.single.publishedAt, DateTime.utc(2026, 12, 5, 16, 30));
    expect(e.single.author, 'Jane Doe');
    expect(e.single.image, 'https://example.com/thumb.jpg');
  });

  test('RSS with BOM, empty description and content:encoded', () {
    const body =
        '\uFEFF\n<?xml version="1.0" encoding="UTF-8"?>'
        '<rss version="2.0" '
        'xmlns:content="http://purl.org/rss/1.0/modules/content/">'
        '<channel><item><title>Поліція пояснила</title>'
        '<link>https://www.pravda.com.ua/news/1/</link>'
        '<pubDate>Mon, 07 Dec 2026 12:04:00 +0200</pubDate>'
        '<content:encoded><![CDATA[<p>Поліцейські &laquo;наголошують&raquo;'
        '&#33;</p>]]></content:encoded><description/></item></channel></rss>';
    final e = HttpFeedReader.parseXmlFeed(body, 'up').single;
    expect(e.summary, 'Поліцейські «наголошують»!');
    expect(e.publishedAt, DateTime.utc(2026, 12, 7, 10, 4));
  });

  test('a site page points to its feed', () {
    const html =
        '<!DOCTYPE html><html><head>'
        '<link rel="stylesheet" href="/a.css">'
        '<link rel="alternate" type="application/rss+xml" title="Feed" '
        'href="/feed/?a=1&amp;b=2"></head><body></body></html>';
    expect(HttpFeedReader.looksLikeHtml(html), isTrue);
    expect(
      HttpFeedReader.discoverFeed(html, Uri.parse('https://dou.ua/lenta/')),
      Uri.parse('https://dou.ua/feed/?a=1&b=2'),
    );
    expect(HttpFeedReader.looksLikeHtml('<?xml version="1.0"?><rss/>'), false);
  });

  test('Atom / YouTube channel feed', () {
    final e = HttpFeedReader.parseXmlFeed(_fixture('youtube.xml'), 'yt');
    expect(e.single.url, 'https://www.youtube.com/watch?v=abc123');
    expect(e.single.summary, 'A short history of the box.');
    expect(e.single.publishedAt, DateTime.utc(2026, 12, 4, 15));
    expect(e.single.author, 'Some Channel');
  });

  test('Telegram web preview: newest first, first sentence as title', () {
    final e = HttpFeedReader.parseTelegram(
      _fixture('telegram.html'),
      'testchan',
      'tg',
    );
    expect(e.map((x) => x.url), [
      'https://t.me/testchan/102',
      'https://t.me/testchan/101',
    ]);
    expect(e.last.title, 'First post.');
    expect(e.last.summary, 'First post. With more text on a second line.');
    expect(e.first.title, 'Second & newer post!');
  });

  test('merge keeps old entries, dates undated ones, drops stale', () {
    final now = DateTime.utc(2026, 12, 6, 12);
    FeedEntry entry(String url, DateTime? at) =>
        FeedEntry(sourceId: 's', title: url, url: url, publishedAt: at);
    final merged = NewsNotifier.merge(
      [
        entry('old', now.subtract(const Duration(days: 2))),
        entry('stale', now.subtract(const Duration(days: 40))),
        entry('kept-date', now.subtract(const Duration(hours: 3))),
      ],
      [entry('new', null), entry('kept-date', null)],
      now: now,
    );
    expect(merged.map((e) => e.url), ['new', 'kept-date', 'old']);
    expect(merged.first.publishedAt, now);
    expect(merged[1].publishedAt, now.subtract(const Duration(hours: 3)));
  });

  test('sources live in Inbox/sources and keep unknown fields', () async {
    final root = await Directory.systemTemp.createTemp('sources');
    addTearDown(() => root.delete(recursive: true));
    final vault = Vault(root);
    final hn = await vault.addSource(type: 'hackernews', handle: 'front_page');
    final again = await vault.addSource(
      type: 'hackernews',
      handle: 'front_page',
    );
    expect(hn.id, 'hackernews-front-page');
    expect(again.id, 'hackernews-front-page-2');
    expect(hn.name, 'Hacker News');
    expect(hn.enabled, isTrue);
    await vault.updateSource(hn.id, {'watch': 'off'});
    await vault.deleteSource(again.id);
    final list = await vault.listSources();
    expect(list.single.enabled, isFalse);
    expect(File('${root.path}/sources/${hn.id}.json').existsSync(), isTrue);
  });

  test('digest numbers entries and keeps valid refs only', () async {
    final llm = _Llm();
    final now = DateTime.utc(2026, 12, 6, 12);
    final entries = [
      FeedEntry(sourceId: 'a', title: 'Flutter 4', url: 'u1', publishedAt: now),
      FeedEntry(
        sourceId: 'b',
        title: 'Flutter 4 again',
        url: 'u2',
        summary: 'Same news',
        publishedAt: now,
      ),
    ];
    final digest = await Digester(llm).run(
      entries,
      DigestPeriod.day,
      sourceNames: {'a': 'Site A', 'b': 'Site B'},
      language: 'uk',
      clock: () => now,
    );
    expect(llm.prompt, contains('Language: uk'));
    expect(llm.prompt, contains('[2] Flutter 4 again (Site B)'));
    expect(digest.sections.single.points.single.refs, [1, 2]);
    expect(digest.entryUrls, ['u1', 'u2']);
    final back = Digest.fromJson(digest.toJson());
    expect(back.headline, 'Flutter 4 is out.');
    expect(back.period, DigestPeriod.day);
  });
}
