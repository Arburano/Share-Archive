import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import '../../core/rate_limiter.dart';
import '../../vault/vtt.dart';
import '../llm.dart';
import '../transcriber.dart';

/// Groq Whisper (free tier): `POST /openai/v1/audio/transcriptions`.
class GroqTranscriber implements Transcriber {
  GroqTranscriber({
    required this.apiKey,
    required this.limiter,
    Dio? dio,
    this.model = 'whisper-large-v3-turbo',
  }) : _dio = dio ?? Dio();

  final Future<String?> Function() apiKey;
  final RateLimiter limiter;
  final Dio _dio;
  final String model;

  static const endpoint = 'https://api.groq.com/openai/v1/audio/transcriptions';

  /// Free tier: 20 requests a minute, 2000 a day (audio seconds are limited
  /// too: 7200 an hour, 28800 a day).
  static const limit = RateLimit(perMinute: 20, perDay: 2000);

  String get limiterKey => 'groq.$model';

  /// Groq rejects larger uploads on the free tier.
  @override
  int get maxBytes => 25 * 1024 * 1024;

  @override
  Set<String> get extensions => const {
    '.flac', '.mp3', '.mp4', '.mpeg', '.mpga', '.m4a', '.ogg', '.opus', //
    '.wav', '.webm',
  };

  @override
  Future<Transcript> transcribe(File audio, {String? language}) async {
    final key = await apiKey();
    if (key == null || key.isEmpty) throw const MissingKey('No Groq key');
    final wait = limiter.tryAcquire(limiterKey);
    if (wait != null) {
      throw QuotaExceeded('Groq daily or minute budget used up', retryAt: wait);
    }
    final Response<Object?> res;
    try {
      res = await _dio.post<Object?>(
        endpoint,
        data: FormData.fromMap({
          'file': await MultipartFile.fromFile(
            audio.path,
            filename: p.basename(audio.path),
          ),
          'model': model,
          'response_format': 'verbose_json',
          'temperature': '0',
          'language': ?language,
        }),
        options: Options(
          headers: {'Authorization': 'Bearer $key'},
          validateStatus: (_) => true,
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
    } on DioException catch (e) {
      throw NetworkError(e.message ?? e.type.name);
    }
    final status = res.statusCode ?? 0;
    final body = res.data;
    final message = body is Map && body['error'] is Map
        ? '${(body['error'] as Map)['message']}'
        : 'HTTP $status';
    switch (status) {
      case 200:
        if (body is! Map) throw const BadResponse('Groq returned no JSON');
        return parse(body.cast<String, Object?>());
      case 401 || 403:
        throw InvalidKey(message);
      case 413:
        throw BadResponse('Audio too large for Groq: $message');
      case 429:
        final retry =
            _retryAfter(res.headers) ??
            DateTime.now().toUtc().add(const Duration(minutes: 1));
        limiter.blockUntil(limiterKey, retry);
        throw QuotaExceeded(message, retryAt: retry);
      case >= 500:
        throw NetworkError(message);
      default:
        throw BadResponse(message);
    }
  }

  static DateTime? _retryAfter(Headers headers) {
    final v = headers.value('retry-after');
    final sec = v == null ? null : double.tryParse(v);
    return sec == null
        ? null
        : DateTime.now().toUtc().add(
            Duration(milliseconds: (sec * 1000).ceil()),
          );
  }

  /// `verbose_json`: segments with start/end seconds.
  static Transcript parse(Map<String, Object?> json) {
    final cues = <Cue>[];
    for (final s in (json['segments'] as List?) ?? const <Object?>[]) {
      if (s is! Map) continue;
      final text = (s['text'] as String?)?.trim() ?? '';
      if (text.isEmpty || _likelyNoise(s)) continue;
      Duration at(Object? v) =>
          Duration(milliseconds: (((v as num?) ?? 0) * 1000).round());
      cues.add(Cue(at(s['start']), at(s['end']), text));
    }
    final text = (json['text'] as String?)?.trim() ?? '';
    final hasSegments = ((json['segments'] as List?) ?? const []).isNotEmpty;
    if (cues.isEmpty && !hasSegments && text.isNotEmpty) {
      final sec = (json['duration'] as num?) ?? 0;
      cues.add(
        Cue(Duration.zero, Duration(milliseconds: (sec * 1000).round()), text),
      );
    }
    return Transcript(cues, language: _iso(json['language'] as String?));
  }

  /// Whisper marks segments it heard as music or silence: a high
  /// no-speech probability with low confidence in the words.
  static bool _likelyNoise(Map<Object?, Object?> s) {
    final noSpeech = (s['no_speech_prob'] as num?)?.toDouble() ?? 0;
    final logprob = (s['avg_logprob'] as num?)?.toDouble() ?? 0;
    final compression = (s['compression_ratio'] as num?)?.toDouble() ?? 1;
    return (noSpeech > 0.6 && logprob < -0.5) ||
        noSpeech > 0.9 ||
        compression > 2.6;
  }

  /// Whisper reports languages by name ("ukrainian"); items use ISO codes.
  static String? _iso(String? name) {
    if (name == null) return null;
    final n = name.toLowerCase();
    if (n.length == 2) return n;
    const map = {
      'ukrainian': 'uk', 'english': 'en', 'russian': 'ru', 'polish': 'pl', //
      'german': 'de', 'french': 'fr', 'spanish': 'es', 'italian': 'it',
      'portuguese': 'pt', 'turkish': 'tr', 'japanese': 'ja', 'korean': 'ko',
      'chinese': 'zh', 'czech': 'cs', 'dutch': 'nl', 'arabic': 'ar',
    };
    return map[n];
  }
}
