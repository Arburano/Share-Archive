import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/rate_limiter.dart';
import '../llm.dart';

/// Gemini models offered on the free tier, with their budgets.
///
/// Limits change; these are the December 2026 free-tier numbers from
/// docs/providers.md. The `-latest` aliases follow Google's current model.
enum GeminiModel {
  flash('gemini-flash-latest', RateLimit(perMinute: 10, perDay: 250)),
  flashLite('gemini-flash-lite-latest', RateLimit(perMinute: 15, perDay: 1000));

  const GeminiModel(this.id, this.limit);

  final String id;
  final RateLimit limit;

  String get limiterKey => 'gemini.$id';

  static GeminiModel byId(String? id) =>
      values.firstWhere((m) => m.id == id, orElse: () => flash);
}

/// [Llm] on Gemini `generateContent` with structured output.
class GeminiLlm implements Llm {
  GeminiLlm({
    required this.apiKey,
    required this.limiter,
    this.gemini = GeminiModel.flash,
    Dio? dio,
    DateTime Function()? clock,
  }) : _dio = dio ?? Dio(),
       _clock = clock ?? DateTime.now;

  /// Loads the key on every call, so a key saved in Settings applies at once.
  final Future<String?> Function() apiKey;
  final RateLimiter limiter;
  final GeminiModel gemini;
  final Dio _dio;
  final DateTime Function() _clock;

  static const _base = 'https://generativelanguage.googleapis.com/v1beta';

  @override
  String get model => gemini.id;

  @override
  Future<Map<String, Object?>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
  }) async {
    final key = await apiKey();
    if (key == null || key.isEmpty) {
      throw const MissingKey('Gemini API key is not set');
    }
    final wait = limiter.tryAcquire(gemini.limiterKey);
    if (wait != null) {
      throw QuotaExceeded('Gemini free-tier budget used up', retryAt: wait);
    }

    final Response<Object?> res;
    try {
      res = await _dio.post<Object?>(
        '$_base/models/${gemini.id}:generateContent',
        data: {
          'systemInstruction': {
            'parts': [
              {'text': system},
            ],
          },
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': 0.2,
            'responseMimeType': 'application/json',
            'responseSchema': schema,
          },
        },
        options: Options(
          headers: {'x-goog-api-key': key},
          responseType: ResponseType.json,
          validateStatus: (_) => true,
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
    } on DioException catch (e) {
      throw NetworkError(e.message ?? e.type.name);
    }

    final body = _asMap(res.data);
    final status = res.statusCode ?? 0;
    if (status != 200) throw _errorFor(status, body);
    return _parse(body);
  }

  ProviderError _errorFor(int status, Map<String, Object?> body) {
    final error = _asMap(body['error']);
    final message = error['message'] as String? ?? 'HTTP $status';
    final reason = jsonEncode(error);
    if (status == 429) {
      limiter.blockUntil(gemini.limiterKey, _retryAt(error, message));
      return QuotaExceeded(message, retryAt: _retryAt(error, message));
    }
    if (status == 401 ||
        status == 403 ||
        reason.contains('API_KEY_INVALID') ||
        reason.contains('API key not valid')) {
      return InvalidKey(message);
    }
    if (status >= 500) return NetworkError(message);
    return BadResponse(message);
  }

  DateTime _retryAt(Map<String, Object?> error, String message) {
    final now = _clock().toUtc();
    for (final d in (error['details'] as List?) ?? const <Object?>[]) {
      final detail = _asMap(d);
      final delay = detail['retryDelay'];
      if (delay is String) {
        final secs = double.tryParse(delay.replaceAll('s', ''));
        if (secs != null) {
          return now.add(Duration(milliseconds: (secs * 1000).ceil()));
        }
      }
    }
    if (message.toLowerCase().contains('per day')) {
      return RateLimiter.nextDayStart(now);
    }
    return now.add(const Duration(minutes: 1));
  }

  Map<String, Object?> _parse(Map<String, Object?> body) {
    final blockReason = _asMap(body['promptFeedback'])['blockReason'];
    if (blockReason != null) throw ContentBlocked('$blockReason');
    final candidates = body['candidates'] as List? ?? const <Object?>[];
    if (candidates.isEmpty) throw const BadResponse('No candidates');
    final candidate = _asMap(candidates.first);
    final finish = candidate['finishReason'];
    if (finish == 'SAFETY' || finish == 'PROHIBITED_CONTENT') {
      throw ContentBlocked('$finish');
    }
    final parts = _asMap(candidate['content'])['parts'] as List? ?? const [];
    final text = parts.map((p) => _asMap(p)['text']).whereType<String>().join();
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map) return decoded.cast<String, Object?>();
    } on FormatException {
      // Falls through to BadResponse.
    }
    throw BadResponse('Not a JSON object (finishReason: $finish)');
  }

  static Map<String, Object?> _asMap(Object? v) {
    if (v is Map) return v.cast<String, Object?>();
    if (v is String && v.isNotEmpty) {
      try {
        final decoded = jsonDecode(v);
        if (decoded is Map) return decoded.cast<String, Object?>();
      } on FormatException {
        return const {};
      }
    }
    return const {};
  }
}
