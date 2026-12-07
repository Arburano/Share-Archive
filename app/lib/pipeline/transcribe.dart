import 'dart:io';

import 'package:path/path.dart' as p;

import '../downloaders/detect.dart';
import '../downloaders/video_downloader.dart';
import '../providers/llm.dart';
import '../providers/transcriber.dart';
import '../vault/item.dart';
import '../vault/vault.dart';
import '../vault/vtt.dart';
import 'step_queue.dart';

/// `transcribe` step: subtitles saved by `fetch`, else speech to text of
/// the video or audio (Groq Whisper, free tier). Result: `transcript.vtt`.
class TranscribeRunner extends StepRunner {
  TranscribeRunner({
    required this.vault,
    required this.transcriber,
    required this.videos,
    required this.staging,
    required this.hasKey,
    this.onProgress,
  });

  final Vault vault;
  final Transcriber transcriber;
  final VideoDownloader videos;
  final Directory staging;
  final Future<bool> Function() hasKey;
  final void Function(String itemId, double percent)? onProgress;

  bool _keyReady = false;

  /// `errors.transcribe` of items skipped for want of a Groq key; they run
  /// once a key is saved.
  static const noKey = 'Add a Groq key in Settings to transcribe';
  static const noSpeech = 'No speech found';

  static const _busy = {'pending', 'running', 'waiting_quota'};

  @override
  String get step => 'transcribe';

  /// Audio goes to an AI service.
  @override
  bool get skipsPrivate => true;

  @override
  bool get marksRunning => true;

  @override
  Future<void> prepare() async => _keyReady = await hasKey();

  static MediaFile? _subtitles(Item item) =>
      item.media.where((m) => m.isSubtitles).firstOrNull;

  /// The file to listen to: fetched audio, then the smallest video.
  static MediaFile? _audioSource(Item item) {
    final av = item.media.where((m) => m.isAudio || m.isVideo).toList()
      ..sort((a, b) {
        if (a.isAudio != b.isAudio) return a.isAudio ? -1 : 1;
        return (a.bytes ?? 0).compareTo(b.bytes ?? 0);
      });
    return av.firstOrNull;
  }

  @override
  StepPlan plan(ItemEntry entry) {
    final item = entry.item;
    if (item.url != null && _busy.contains(item.status['fetch'] ?? 'pending')) {
      return const WaitStep();
    }
    if (_subtitles(item) != null) return const RunStep();
    final url = item.url == null ? null : Uri.tryParse(item.url!);
    final canGetAudio =
        _audioSource(item) != null ||
        (url != null &&
            videos.available &&
            prefersYtDlp(url) &&
            (item.kind == 'video' || item.durationSec != null));
    if (!canGetAudio) return const SkipStep();
    if (!_keyReady) return const SkipStep(noKey);
    return const RunStep();
  }

  @override
  Future<void> run(ItemEntry entry) async {
    final item = entry.item;
    final subs = _subtitles(item);
    if (subs != null) {
      final cues = parseVtt(await File(subs.absolutePath).readAsString());
      if (hasSpeech(cues.map((c) => c.text).join('\n'))) {
        await vault.saveTranscript(item.id, toVtt(cues));
        return;
      }
    }

    final dir = Directory(p.join(staging.path, 'audio-${item.id}'));
    if (dir.existsSync()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    try {
      final audio = await _audioFile(item, dir);
      if (audio.lengthSync() > transcriber.maxBytes) {
        throw const DownloadFailed(
          'Too long for free transcription (over 25 MB of audio, '
          'about 1.5 hours)',
        );
      }
      final t = await transcriber.transcribe(audio);
      if (t.isEmpty || !hasSpeech(t.cues.map((c) => c.text).join('\n'))) {
        // Music, noise or silence: nothing to read or summarize.
        await vault.setStep(item.id, step, 'skipped', error: noSpeech);
        return;
      }
      await vault.saveTranscript(item.id, toVtt(t.cues), language: t.language);
    } finally {
      if (dir.existsSync()) await dir.delete(recursive: true);
    }
  }

  Future<File> _audioFile(Item item, Directory dir) async {
    void progress(double pct) => onProgress?.call(item.id, pct);
    final local = _audioSource(item);
    if (local != null) {
      final f = File(local.absolutePath);
      final fits =
          f.lengthSync() <= transcriber.maxBytes &&
          transcriber.extensions.contains(local.extension);
      if (fits) return f;
      if (!videos.available) {
        throw const DownloadFailed(
          'This file is too large to transcribe on this device',
        );
      }
      return videos.audioForTranscript(f.path, dir, onProgress: progress);
    }
    return videos.audioForTranscript(item.url!, dir, onProgress: progress);
  }
}
