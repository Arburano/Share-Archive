/// Failures of external AI providers (docs/providers.md).
sealed class ProviderError implements Exception {
  const ProviderError(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No API key saved for the provider.
final class MissingKey extends ProviderError {
  const MissingKey(super.message);
}

/// The provider rejected the key.
final class InvalidKey extends ProviderError {
  const InvalidKey(super.message);
}

/// Free-tier quota is used up; try again at [retryAt].
final class QuotaExceeded extends ProviderError {
  const QuotaExceeded(super.message, {required this.retryAt});

  final DateTime retryAt;
}

/// No connection or the provider is temporarily unavailable.
final class NetworkError extends ProviderError {
  const NetworkError(super.message);
}

/// The provider refused the content (safety filters).
final class ContentBlocked extends ProviderError {
  const ContentBlocked(super.message);
}

/// The request or the response was not what we expected.
final class BadResponse extends ProviderError {
  const BadResponse(super.message);
}

/// A downloader (yt-dlp, page fetch) got nothing usable for this URL:
/// private, removed, not a video, unsupported. Retried only with backoff.
final class DownloadFailed extends ProviderError {
  const DownloadFailed(super.message, {this.noVideo = false});

  /// The page exists but has no video (an image post, a text tweet).
  final bool noVideo;
}

/// Text generation (Gemini Flash; Mistral as a fallback later).
abstract interface class Llm {
  /// Model id, recorded next to generated data.
  String get model;

  /// Generates a JSON object that matches [schema] (OpenAPI subset with
  /// upper-case types, as Gemini `responseSchema` expects).
  ///
  /// Throws [ProviderError].
  Future<Map<String, Object?>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
  });
}
