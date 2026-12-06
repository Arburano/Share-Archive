import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/core/rate_limiter.dart';
import 'package:share_archive/pipeline/enrich.dart';
import 'package:share_archive/providers/gemini/gemini_llm.dart';
import 'package:share_archive/providers/llm.dart';

/// Answers every request with a recorded fixture and remembers the request.
class FixtureAdapter implements HttpClientAdapter {
  FixtureAdapter(this.fixture, {this.status = 200});

  final String fixture;
  final int status;
  RequestOptions? last;
  Object? lastBody;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    lastBody = options.data;
    final body = File('test/fixtures/gemini/$fixture').readAsStringSync();
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final now = DateTime.utc(2026, 12, 6, 12);
  late RateLimiter limiter;

  setUp(() {
    limiter = RateLimiter({
      for (final m in GeminiModel.values) m.limiterKey: m.limit,
    }, clock: () => now);
  });

  GeminiLlm llm(FixtureAdapter adapter, {String? key = 'test-key'}) =>
      GeminiLlm(
        apiKey: () async => key,
        limiter: limiter,
        dio: Dio()..httpClientAdapter = adapter,
        clock: () => now,
      );

  Future<Map<String, Object?>> call(GeminiLlm l) => l.generateJson(
    system: EnrichStep.system,
    prompt: 'Content: hi',
    schema: EnrichStep.schema,
  );

  test('sends a structured-output request and parses the JSON text', () async {
    final adapter = FixtureAdapter('ok.json');
    final out = await call(llm(adapter));
    expect(out['title'], 'Аукціон наосліп');
    expect(
      adapter.last!.uri.path,
      endsWith('gemini-flash-latest:generateContent'),
    );
    expect(adapter.last!.headers['x-goog-api-key'], 'test-key');
    final body = adapter.lastBody! as Map<String, Object?>;
    final config = body['generationConfig']! as Map<String, Object?>;
    expect(config['responseMimeType'], 'application/json');
    expect(jsonEncode(config['responseSchema']), contains('contentType'));
    expect(limiter.usedToday(GeminiModel.flash.limiterKey), 1);
  });

  test('429 becomes QuotaExceeded with the RetryInfo delay', () async {
    final l = llm(FixtureAdapter('quota.json', status: 429));
    await expectLater(
      call(l),
      throwsA(
        isA<QuotaExceeded>().having(
          (e) => e.retryAt,
          'retryAt',
          now.add(const Duration(seconds: 34)),
        ),
      ),
    );
    // The limiter now holds further requests without hitting the network.
    expect(
      limiter.tryAcquire(GeminiModel.flash.limiterKey),
      now.add(const Duration(seconds: 34)),
    );
  });

  test('a rejected key is InvalidKey', () async {
    await expectLater(
      call(llm(FixtureAdapter('invalid_key.json', status: 400))),
      throwsA(isA<InvalidKey>()),
    );
  });

  test('blocked prompt is ContentBlocked', () async {
    await expectLater(
      call(llm(FixtureAdapter('blocked.json'))),
      throwsA(isA<ContentBlocked>()),
    );
  });

  test('no key is MissingKey and spends no budget', () async {
    await expectLater(
      call(llm(FixtureAdapter('ok.json'), key: null)),
      throwsA(isA<MissingKey>()),
    );
    expect(limiter.usedToday(GeminiModel.flash.limiterKey), 0);
  });
}
