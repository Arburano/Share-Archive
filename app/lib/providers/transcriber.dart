import 'dart:io';

import '../vault/vtt.dart';

/// Speech to text result.
class Transcript {
  const Transcript(this.cues, {this.language});

  final List<Cue> cues;

  /// ISO 639-1 code, when the provider detected it.
  final String? language;

  bool get isEmpty => cues.isEmpty;
}

/// Speech to text (Groq Whisper; Mistral Voxtral later). Throws
/// `ProviderError`.
abstract interface class Transcriber {
  /// Largest file the provider accepts.
  int get maxBytes;

  /// File types the provider accepts as they are.
  Set<String> get extensions;

  Future<Transcript> transcribe(File audio, {String? language});
}
