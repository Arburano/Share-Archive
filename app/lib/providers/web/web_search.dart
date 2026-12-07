import 'package:dio/dio.dart';

import '../../core/rate_limiter.dart';
import '../llm.dart';

/// One search hit from a free public source.
class WebResult {
  const WebResult({
    required this.title,
    required this.url,
    required this.source,
    this.snippet = '',
    this.publishedAt,
  });

  factory WebResult.fromJson(Map<String, Object?> j) => WebResult(
    title: j['title']! as String,
    url: j['url']! as String,
    source: j['source']! as String,
    snippet: j['snippet'] as String? ?? '',
    publishedAt: DateTime.tryParse(j['publishedAt'] as String? ?? ''),
  );

  final String title;
  final String url;

  /// Provider id: `wikipedia`, `hackernews`, `reddit`.
  final String source;
  final String snippet;
  final DateTime? publishedAt;

  Map<String, Object?> toJson() => {
    'title': title,
    'url': url,
    'source': source,
    if (snippet.isNotEmpty) 'snippet': snippet,
    if (publishedAt != null) 'publishedAt': publishedAt!.toIso8601String(),
  };
}

/// Free search without keys (docs/discovery.md, «Прямі безкоштовні»).
abstract interface class WebSearch {
  /// Provider id, also the rate limiter key.
  String get id;

  /// Throws [ProviderError].
  Future<List<WebResult>> search(
    String query, {
    int limit = 5,
    String language = 'en',
  });
}

/// Budgets for the free public APIs; polite numbers, not published quotas.
const webSearchLimits = {
  'wikipedia': RateLimit(perMinute: 60, perDay: 5000),
  'hackernews': RateLimit(perMinute: 60, perDay: 5000),
  'reddit': RateLimit(perMinute: 10, perDay: 1000),
};

/// Shared GET + error mapping for the free JSON APIs.
abstract class JsonWebSearch implements WebSearch {
  JsonWebSearch({required this.limiter, Dio? dio}) : dio = dio ?? Dio();

  final RateLimiter limiter;
  final Dio dio;

  /// Generic client name; no personal details (AGENTS.md).
  static const userAgent = 'ShareArchive/0.1 (personal archive app)';

  Future<Map<String, Object?>> getJson(
    String url, {
    Map<String, Object?>? query,
  }) async {
    final wait = limiter.tryAcquire(id);
    if (wait != null) throw QuotaExceeded('$id budget used up', retryAt: wait);
    final Response<Object?> res;
    try {
      res = await dio.get<Object?>(
        url,
        queryParameters: query,
        options: Options(
          headers: {'User-Agent': userAgent, 'Accept': 'application/json'},
          responseType: ResponseType.json,
          validateStatus: (_) => true,
          receiveTimeout: const Duration(seconds: 20),
        ),
      );
    } on DioException catch (e) {
      throw NetworkError(e.message ?? e.type.name);
    }
    final status = res.statusCode ?? 0;
    if (status == 429) {
      final retry = DateTime.now().toUtc().add(const Duration(minutes: 1));
      limiter.blockUntil(id, retry);
      throw QuotaExceeded('$id: too many requests', retryAt: retry);
    }
    if (status >= 500) throw NetworkError('$id: HTTP $status');
    if (status != 200) throw BadResponse('$id: HTTP $status');
    final data = res.data;
    if (data is Map) return data.cast<String, Object?>();
    throw BadResponse('$id: not a JSON object');
  }

  static String plain(String? html) => decodeEntities(
    (html ?? '').replaceAll(RegExp('<[^>]+>'), ' '),
  ).replaceAll(RegExp(r'\s+'), ' ').trim();

  static const _entities = {
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': ' ',
    'ndash': '–',
    'mdash': '—',
    'hellip': '…',
    'laquo': '«',
    'raquo': '»',
    'lsquo': '‘',
    'rsquo': '’',
    'ldquo': '“',
    'rdquo': '”',
    'copy': '©',
  };

  /// Named (common ones) and numeric HTML entities.
  static String decodeEntities(String s) =>
      s.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);'), (m) {
        final e = m.group(1)!;
        int? code;
        if (e.startsWith('#x') || e.startsWith('#X')) {
          code = int.tryParse(e.substring(2), radix: 16);
        } else if (e.startsWith('#')) {
          code = int.tryParse(e.substring(1));
        } else {
          return _entities[e] ?? m.group(0)!;
        }
        return code == null || code > 0x10FFFF
            ? m.group(0)!
            : String.fromCharCode(code);
      });

  static String clip(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max - 1).trimRight()}…';
}

/// Wikipedia article intros via the MediaWiki API.
class WikipediaSearch extends JsonWebSearch {
  WikipediaSearch({required super.limiter, super.dio});

  @override
  String get id => 'wikipedia';

  @override
  Future<List<WebResult>> search(
    String query, {
    int limit = 5,
    String language = 'en',
  }) async {
    final lang = RegExp(r'^[a-z]{2,3}$').hasMatch(language) ? language : 'en';
    final j = await getJson(
      'https://$lang.wikipedia.org/w/api.php',
      query: {
        'action': 'query',
        'format': 'json',
        'formatversion': '2',
        'generator': 'search',
        'gsrsearch': query,
        'gsrlimit': '$limit',
        'prop': 'extracts|info',
        'exintro': '1',
        'explaintext': '1',
        'exchars': '1200',
        'inprop': 'url',
        'origin': '*',
      },
    );
    final pages = ((j['query'] as Map?)?['pages'] as List?) ?? const [];
    final sorted = [for (final p in pages) (p as Map).cast<String, Object?>()]
      ..sort(
        (a, b) =>
            ((a['index'] as num?) ?? 0).compareTo(b['index'] as num? ?? 0),
      );
    return [
      for (final p in sorted)
        if (p['fullurl'] is String)
          WebResult(
            title: p['title']! as String,
            url: p['fullurl']! as String,
            source: id,
            snippet: JsonWebSearch.clip(
              (p['extract'] as String? ?? '').trim(),
              1200,
            ),
          ),
    ];
  }
}

/// Hacker News stories via the Algolia search API.
class HackerNewsSearch extends JsonWebSearch {
  HackerNewsSearch({required super.limiter, super.dio});

  @override
  String get id => 'hackernews';

  @override
  Future<List<WebResult>> search(
    String query, {
    int limit = 5,
    String language = 'en',
  }) async {
    final j = await getJson(
      'https://hn.algolia.com/api/v1/search',
      query: {'query': query, 'tags': 'story', 'hitsPerPage': '$limit'},
    );
    return [
      for (final h in (j['hits'] as List?) ?? const [])
        if ((h as Map)['title'] is String) parseHit(h.cast<String, Object?>()),
    ];
  }

  static WebResult parseHit(Map<String, Object?> h) {
    final objectId = h['objectID'];
    final points = h['points'];
    final comments = h['num_comments'];
    final text = JsonWebSearch.plain(h['story_text'] as String?);
    return WebResult(
      title: h['title']! as String,
      url:
          h['url'] as String? ??
          'https://news.ycombinator.com/item?id=$objectId',
      source: 'hackernews',
      snippet: [
        if (points != null) '$points points',
        if (comments != null) '$comments comments',
        if (text.isNotEmpty) JsonWebSearch.clip(text, 600),
      ].join(' · '),
      publishedAt: DateTime.tryParse(h['created_at'] as String? ?? ''),
    );
  }
}

/// Reddit posts via the public `search.json`.
class RedditSearch extends JsonWebSearch {
  RedditSearch({required super.limiter, super.dio});

  @override
  String get id => 'reddit';

  @override
  Future<List<WebResult>> search(
    String query, {
    int limit = 5,
    String language = 'en',
  }) async {
    final j = await getJson(
      'https://www.reddit.com/search.json',
      query: {
        'q': query,
        'limit': '$limit',
        'sort': 'relevance',
        't': 'year',
        'raw_json': '1',
      },
    );
    return parseListing(j);
  }

  static List<WebResult> parseListing(Map<String, Object?> j) {
    final children = ((j['data'] as Map?)?['children'] as List?) ?? const [];
    return [
      for (final c in children)
        if ((c as Map)['data'] is Map)
          () {
            final d = (c['data']! as Map).cast<String, Object?>();
            final created = (d['created_utc'] as num?)?.toInt();
            final self = (d['selftext'] as String? ?? '').trim();
            return WebResult(
              title: d['title'] as String? ?? '',
              url: 'https://www.reddit.com${d['permalink']}',
              source: 'reddit',
              snippet: [
                'r/${d['subreddit']}',
                if (d['score'] != null) '${d['score']} points',
                if (self.isNotEmpty) JsonWebSearch.clip(self, 600),
              ].join(' · '),
              publishedAt: created == null
                  ? null
                  : DateTime.fromMillisecondsSinceEpoch(
                      created * 1000,
                      isUtc: true,
                    ),
            );
          }(),
    ];
  }
}
