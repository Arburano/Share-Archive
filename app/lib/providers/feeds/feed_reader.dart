import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:xml/xml.dart';

import '../../core/rate_limiter.dart';
import '../../vault/source.dart';
import '../llm.dart';
import '../web/web_search.dart';

/// One news entry from a source. Lives only in the News cache until the
/// user saves it to the archive.
class FeedEntry {
  const FeedEntry({
    required this.sourceId,
    required this.title,
    required this.url,
    this.summary = '',
    this.publishedAt,
    this.author,
    this.image,
  });

  factory FeedEntry.fromJson(Map<String, Object?> j) => FeedEntry(
    sourceId: j['sourceId']! as String,
    title: j['title']! as String,
    url: j['url']! as String,
    summary: j['summary'] as String? ?? '',
    publishedAt: DateTime.tryParse(j['publishedAt'] as String? ?? ''),
    author: j['author'] as String?,
    image: j['image'] as String?,
  );

  final String sourceId;
  final String title;
  final String url;
  final String summary;
  final DateTime? publishedAt;
  final String? author;
  final String? image;

  /// Stable id across refreshes.
  String get id => sha1.convert(utf8.encode(url)).toString().substring(0, 16);

  Map<String, Object?> toJson() => {
    'sourceId': sourceId,
    'title': title,
    'url': url,
    if (summary.isNotEmpty) 'summary': summary,
    if (publishedAt != null)
      'publishedAt': publishedAt!.toUtc().toIso8601String(),
    'author': ?author,
    'image': ?image,
  };
}

/// Reads the latest entries of a [Source] from its free public feed.
abstract interface class FeedReader {
  /// Throws [ProviderError].
  Future<List<FeedEntry>> read(Source source);
}

/// Budgets for feed fetching; polite numbers.
const feedLimits = {'feeds': RateLimit(perMinute: 30, perDay: 2000)};

/// RSS/Atom (sites, YouTube channels), Reddit JSON, Hacker News front page
/// via Algolia and public Telegram channels via `t.me/s/`.
class HttpFeedReader implements FeedReader {
  HttpFeedReader({required this.limiter, Dio? dio}) : _dio = dio ?? Dio();

  final RateLimiter limiter;
  final Dio _dio;

  @override
  Future<List<FeedEntry>> read(Source source) async {
    final h = source.handle.trim();
    switch (source.type) {
      case 'rss':
      case 'site':
        final url = h.startsWith('http') ? h : 'https://$h';
        final body = await _get(url, 'feeds');
        if (!looksLikeHtml(body)) return parseXmlFeed(body, source.id);
        // A site address: follow its <link rel="alternate"> feed.
        final feed = discoverFeed(body, Uri.parse(url));
        if (feed == null) {
          throw const BadResponse('No RSS or Atom feed found on this page');
        }
        return parseXmlFeed(await _get(feed.toString(), 'feeds'), source.id);
      case 'youtube_channel':
        final url = h.startsWith('http')
            ? h
            : 'https://www.youtube.com/feeds/videos.xml?channel_id=$h';
        return parseXmlFeed(await _get(url, 'feeds'), source.id);
      case 'subreddit':
        final name = h
            .replaceFirst(RegExp(r'^https?://(www\.|old\.)?reddit\.com'), '')
            .replaceFirst(RegExp('^/?r/'), '')
            .replaceAll('/', '');
        // RSS is less often blocked for clients without an account than
        // the JSON API; JSON is the fallback.
        try {
          return parseXmlFeed(
            await _get(
              'https://www.reddit.com/r/$name/top/.rss?t=day',
              'reddit',
            ),
            source.id,
          );
        } on BadResponse {
          final body = await _get(
            'https://www.reddit.com/r/$name/top.json?t=day&limit=25&raw_json=1',
            'reddit',
          );
          return [
            for (final r in RedditSearch.parseListing(_json(body)))
              _fromWeb(r, source.id),
          ];
        }
      case 'hackernews':
        final body = await _get(
          'https://hn.algolia.com/api/v1/search?tags=front_page&hitsPerPage=30',
          'hackernews',
        );
        return [
          for (final h in (_json(body)['hits'] as List?) ?? const [])
            if ((h as Map)['title'] is String)
              _fromWeb(
                HackerNewsSearch.parseHit(h.cast<String, Object?>()),
                source.id,
              ),
        ];
      case 'tg_channel':
        final name = h
            .replaceFirst(RegExp(r'^https?://t\.me/(s/)?'), '')
            .replaceFirst('@', '');
        return parseTelegram(
          await _get('https://t.me/s/$name', 'feeds'),
          name,
          source.id,
        );
      default:
        throw BadResponse('${source.type} is not readable without Trawl');
    }
  }

  static FeedEntry _fromWeb(WebResult r, String sourceId) => FeedEntry(
    sourceId: sourceId,
    title: r.title,
    url: r.url,
    summary: r.snippet,
    publishedAt: r.publishedAt,
  );

  Future<String> _get(String url, String limiterKey) async {
    final wait = limiter.tryAcquire(limiterKey);
    if (wait != null) {
      throw QuotaExceeded('$limiterKey budget used up', retryAt: wait);
    }
    final Response<String> res;
    try {
      res = await _dio.get<String>(
        url,
        options: Options(
          headers: {
            'User-Agent': JsonWebSearch.userAgent,
            'Accept':
                'application/rss+xml, application/atom+xml, '
                'application/xml;q=0.9, text/html;q=0.8, */*;q=0.5',
          },
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
          receiveTimeout: const Duration(seconds: 20),
        ),
      );
    } on DioException catch (e) {
      throw NetworkError(e.message ?? e.type.name);
    }
    final status = res.statusCode ?? 0;
    if (status == 429) {
      final retry = DateTime.now().toUtc().add(const Duration(minutes: 5));
      limiter.blockUntil(limiterKey, retry);
      throw QuotaExceeded('Too many requests', retryAt: retry);
    }
    if (status >= 500) throw NetworkError('HTTP $status');
    if (status != 200) throw BadResponse('HTTP $status');
    return res.data ?? '';
  }

  static bool looksLikeHtml(String body) {
    final head = body.substring(0, body.length.clamp(0, 2000)).toLowerCase();
    return head.contains('<html') || head.contains('<!doctype html');
  }

  /// The first RSS/Atom feed a page advertises in its `<head>`.
  static Uri? discoverFeed(String html, Uri page) {
    for (final m in RegExp(
      '<link[^>]+>',
      caseSensitive: false,
    ).allMatches(html)) {
      final tag = m.group(0)!;
      String? attr(String name) => RegExp(
        '$name\\s*=\\s*["\']([^"\']+)["\']',
        caseSensitive: false,
      ).firstMatch(tag)?.group(1);
      final type = attr('type')?.toLowerCase() ?? '';
      if ((attr('rel')?.toLowerCase() ?? '') != 'alternate') continue;
      if (!type.contains('rss') && !type.contains('atom')) continue;
      final href = attr('href');
      if (href == null) continue;
      return page.resolve(JsonWebSearch.decodeEntities(href));
    }
    return null;
  }

  static Map<String, Object?> _json(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map) return j.cast<String, Object?>();
    } on FormatException {
      // Falls through.
    }
    throw const BadResponse('Not JSON');
  }

  /// RSS 2.0 or Atom.
  static List<FeedEntry> parseXmlFeed(String body, String sourceId) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(body.replaceFirst('\uFEFF', '').trimLeft());
    } on XmlException catch (e) {
      throw BadResponse('Not a feed: ${e.message}');
    }
    String? text(XmlElement e, String name) {
      final found = e.findElements(name);
      if (found.isEmpty) return null;
      final t = found.first.innerText.trim();
      return t.isEmpty ? null : t;
    }

    String? media(XmlElement e) {
      for (final el in e.descendants.whereType<XmlElement>()) {
        final n = el.name.local;
        if ((n == 'thumbnail' || n == 'content') &&
            el.getAttribute('url') != null) {
          return el.getAttribute('url');
        }
        if (n == 'enclosure' &&
            (el.getAttribute('type') ?? '').startsWith('image/')) {
          return el.getAttribute('url');
        }
      }
      return null;
    }

    final out = <FeedEntry>[];
    // RSS
    for (final item in doc.findAllElements('item')) {
      final link = text(item, 'link') ?? text(item, 'guid');
      final title = text(item, 'title');
      if (link == null || title == null) continue;
      out.add(
        FeedEntry(
          sourceId: sourceId,
          title: JsonWebSearch.plain(title),
          url: link,
          summary: JsonWebSearch.clip(
            JsonWebSearch.plain(
              text(item, 'description') ?? text(item, 'content:encoded'),
            ),
            600,
          ),
          publishedAt: _date(text(item, 'pubDate') ?? text(item, 'dc:date')),
          author: text(item, 'dc:creator') ?? text(item, 'author'),
          image: media(item),
        ),
      );
    }
    // Atom (YouTube channel feeds too)
    for (final entry in doc.findAllElements('entry')) {
      final links = entry.findElements('link').toList();
      final link =
          links
              .where(
                (l) => (l.getAttribute('rel') ?? 'alternate') == 'alternate',
              )
              .map((l) => l.getAttribute('href'))
              .firstWhere((h) => h != null, orElse: () => null) ??
          (links.isEmpty ? null : links.first.getAttribute('href'));
      final title = text(entry, 'title');
      if (link == null || title == null) continue;
      String? description;
      for (final el in entry.descendants.whereType<XmlElement>()) {
        if (el.name.local == 'description' ||
            el.name.local == 'summary' ||
            el.name.local == 'content') {
          final t = el.innerText.trim();
          if (t.isNotEmpty) {
            description = t;
            break;
          }
        }
      }
      final author = entry.findElements('author').firstOrNull;
      out.add(
        FeedEntry(
          sourceId: sourceId,
          title: JsonWebSearch.plain(title),
          url: link,
          summary: JsonWebSearch.clip(JsonWebSearch.plain(description), 600),
          publishedAt: _date(
            text(entry, 'published') ?? text(entry, 'updated'),
          ),
          author: author == null ? null : text(author, 'name'),
          image: media(entry),
        ),
      );
    }
    return out;
  }

  /// Posts of a public channel from its `t.me/s/<name>` web preview.
  static List<FeedEntry> parseTelegram(
    String html,
    String channel,
    String sourceId,
  ) {
    final out = <FeedEntry>[];
    final blocks = html.split('tgme_widget_message_wrap').skip(1);
    for (final b in blocks) {
      final post = RegExp(r'data-post="([^"]+)"').firstMatch(b)?.group(1);
      if (post == null) continue;
      final textMatch = RegExp(
        r'tgme_widget_message_text[^>]*>(.*?)</div>',
        dotAll: true,
      ).firstMatch(b);
      final raw = textMatch?.group(1) ?? '';
      final text = JsonWebSearch.plain(raw.replaceAll('<br/>', '\n'));
      if (text.isEmpty) continue;
      final time = RegExp(r'<time[^>]*datetime="([^"]+)"').firstMatch(b);
      final firstLine = text.split(RegExp(r'(?<=[.!?])\s')).first;
      out.add(
        FeedEntry(
          sourceId: sourceId,
          title: JsonWebSearch.clip(firstLine, 140),
          url: 'https://t.me/$post',
          summary: JsonWebSearch.clip(text, 600),
          publishedAt: DateTime.tryParse(time?.group(1) ?? ''),
          author: '@$channel',
        ),
      );
    }
    return out.reversed.toList();
  }

  static const _months = {
    'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6, //
    'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12,
  };

  /// ISO 8601 or RFC 822 (`Sat, 06 Dec 2026 10:00:00 +0200`).
  static DateTime? _date(String? s) {
    if (s == null) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso.toUtc();
    final m = RegExp(
      r'(\d{1,2})\s+(\w{3})\w*\s+(\d{4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{4}|[A-Z]{1,4})?',
    ).firstMatch(s);
    if (m == null) return null;
    final month = _months[m.group(2)];
    if (month == null) return null;
    var t = DateTime.utc(
      int.parse(m.group(3)!),
      month,
      int.parse(m.group(1)!),
      int.parse(m.group(4)!),
      int.parse(m.group(5)!),
      int.tryParse(m.group(6) ?? '') ?? 0,
    );
    final zone = m.group(7);
    if (zone != null && RegExp(r'^[+-]\d{4}$').hasMatch(zone)) {
      final sign = zone.startsWith('-') ? -1 : 1;
      final offset = Duration(
        hours: int.parse(zone.substring(1, 3)),
        minutes: int.parse(zone.substring(3, 5)),
      );
      t = sign > 0 ? t.subtract(offset) : t.add(offset);
    }
    return t;
  }
}
