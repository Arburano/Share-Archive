import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/core/rate_limiter.dart';
import 'package:share_archive/pipeline/evidence.dart';
import 'package:share_archive/providers/llm.dart';
import 'package:share_archive/providers/web/web_search.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.fixture, {this.status = 200});

  final String fixture;
  final int status;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    return ResponseBody.fromString(
      File('test/fixtures/web/$fixture').readAsStringSync(),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Fixed implements WebSearch {
  _Fixed(this.id, this.results, {this.error});

  @override
  final String id;
  final List<WebResult> results;
  final ProviderError? error;

  @override
  Future<List<WebResult>> search(
    String query, {
    int limit = 5,
    String language = 'en',
  }) async {
    if (error != null) throw error!;
    return results.take(limit).toList();
  }
}

WebResult _r(String url) => WebResult(title: url, url: url, source: 'x');

void main() {
  late RateLimiter limiter;
  setUp(() => limiter = RateLimiter(webSearchLimits));

  Dio dio(_Adapter a) => Dio()..httpClientAdapter = a;

  test('Wikipedia: pages in search order, language host', () async {
    final a = _Adapter('wikipedia.json');
    final r = await WikipediaSearch(
      limiter: limiter,
      dio: dio(a),
    ).search('blind auction', language: 'uk');
    expect(a.last!.uri.host, 'uk.wikipedia.org');
    expect(a.last!.headers['User-Agent'], JsonWebSearch.userAgent);
    expect(r.map((e) => e.title), ['Blind auction', 'Storage Wars']);
    expect(r.first.snippet, startsWith('A blind auction'));
  });

  test('Hacker News: link-less stories point to the thread', () async {
    final r = await HackerNewsSearch(
      limiter: limiter,
      dio: dio(_Adapter('hackernews.json')),
    ).search('auction');
    expect(r.first.url, 'https://example.com/game');
    expect(r.first.snippet, contains('120 points'));
    expect(r.last.url, 'https://news.ycombinator.com/item?id=41000002');
    expect(r.last.snippet, contains('auction formats & rules'));
  });

  test('Reddit: permalink, subreddit and date', () async {
    final r = await RedditSearch(
      limiter: limiter,
      dio: dio(_Adapter('reddit.json')),
    ).search('blind bidding');
    expect(
      r.single.url,
      'https://www.reddit.com/r/gamedesign/comments/abc/blind_bidding/',
    );
    expect(r.single.snippet, startsWith('r/gamedesign · 87 points'));
    expect(r.single.publishedAt!.year, 2025);
  });

  test('HTTP 429 becomes QuotaExceeded and holds the provider', () async {
    final s = RedditSearch(
      limiter: limiter,
      dio: dio(_Adapter('reddit.json', status: 429)),
    );
    await expectLater(s.search('x'), throwsA(isA<QuotaExceeded>()));
    expect(limiter.tryAcquire('reddit'), isNotNull);
  });

  test('gatherEvidence interleaves, dedupes and skips failures', () async {
    final out = await gatherEvidence(
      [
        _Fixed('a', [_r('1'), _r('2'), _r('3')]),
        _Fixed('b', [_r('2'), _r('4')]),
        _Fixed('c', const [], error: const BadResponse('down')),
      ],
      [(query: 'q', language: 'en')],
    );
    expect(out.map((e) => e.url), ['1', '2', '4', '3']);
  });

  test('gatherEvidence reports offline when every call fails so', () async {
    await expectLater(
      gatherEvidence(
        [_Fixed('a', const [], error: const NetworkError('offline'))],
        [(query: 'q', language: 'en')],
      ),
      throwsA(isA<NetworkError>()),
    );
  });
}
