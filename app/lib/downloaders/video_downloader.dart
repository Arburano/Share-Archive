/// Videos and posts of social platforms through yt-dlp (Android:
/// youtubedl-android over Pigeon). Arguments and output parsing live here
/// so they can be tested without a device.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../platform/downloader_api.g.dart';
import '../providers/llm.dart';

/// The network is metered and videos download on Wi-Fi only.
final class MeteredNetwork implements Exception {
  const MeteredNetwork();
}

/// Files and metadata yt-dlp wrote into a folder.
class VideoFetch {
  const VideoFetch({
    required this.info,
    this.video,
    this.thumbnail,
    this.subtitles = const [],
  });

  /// `<name>.info.json`, already trimmed with [trimInfo].
  final Map<String, Object?> info;
  final File? video;
  final File? thumbnail;
  final List<File> subtitles;

  String? get title => _s(info['title']) ?? _s(info['fulltitle']);
  String? get description => _s(info['description']);
  String? get author =>
      _s(info['uploader']) ?? _s(info['channel']) ?? _s(info['creator']);
  double? get durationSec => (info['duration'] as num?)?.toDouble();
  String? get language => _s(info['language']);

  DateTime? get publishedAt {
    final ts = info['timestamp'];
    if (ts is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        (ts * 1000).round(),
        isUtc: true,
      );
    }
    final d = _s(info['upload_date']);
    if (d == null || d.length != 8) return null;
    return DateTime.tryParse(
      '${d.substring(0, 4)}-${d.substring(4, 6)}-${d.substring(6)}T00:00:00Z',
    );
  }

  static String? _s(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  /// `content.md` for the item: title, author and the full description.
  String toMarkdown() {
    final b = StringBuffer();
    if (title != null) b.writeln('# $title\n');
    final meta = [?author, ?_s(info['extractor_key'])].join(' · ');
    if (meta.isNotEmpty) b.writeln('$meta\n');
    if (description != null) b.writeln(description);
    final chapters = info['chapters'];
    if (chapters is List && chapters.isNotEmpty) {
      b.writeln('\n## Chapters');
      for (final c in chapters.whereType<Map<Object?, Object?>>()) {
        final start = (c['start_time'] as num?)?.toInt() ?? 0;
        final m = start ~/ 60;
        final s = (start % 60).toString().padLeft(2, '0');
        b.writeln('- $m:$s ${c['title'] ?? ''}');
      }
    }
    return b.toString().trim();
  }
}

/// Download policy from Settings.
enum VideoMode {
  /// Metadata, subtitles and the thumbnail only.
  off,

  /// The video file too, but only on an unmetered network.
  wifi,
  always;

  static VideoMode byName(String? name) =>
      values.firstWhere((m) => m.name == name, orElse: () => VideoMode.wifi);
}

abstract interface class VideoDownloader {
  /// False where yt-dlp is not bundled (Windows, tests).
  bool get available;

  /// yt-dlp version, after unpacking it on first use.
  Future<String> version();

  /// Updates yt-dlp; returns a short status.
  Future<String> update();

  Future<bool> isMetered();

  /// Metadata, thumbnail, subtitles and (when [withVideo]) the video of
  /// [url], written into [dir]. [cookies] is a Netscape `cookies.txt` of
  /// the user's own account for the site, if signed in.
  /// Throws [DownloadFailed], [NetworkError].
  Future<VideoFetch> fetch(
    String url,
    Directory dir, {
    required bool withVideo,
    File? cookies,
    void Function(double percent)? onProgress,
  });

  /// A small audio file of [source] (a URL or a local file) for speech to
  /// text: mono MP3 at 32 kbit/s (~14 MB an hour).
  Future<File> audioForTranscript(
    String source,
    Directory dir, {
    void Function(double percent)? onProgress,
  });
}

/// Arguments and output parsing; no I/O beyond the given folder.
abstract final class YtDlp {
  /// Saved videos stay small and play everywhere: ≤720p, H.264/AAC in MP4.
  static const maxHeight = 720;
  static const maxFileSize = '500M';

  /// Subtitle languages tried, original-language auto captions included.
  static const subLangs = 'uk.*,en.*,ru.*,-live_chat';

  static List<String> fetchArgs(
    Directory dir, {
    required bool withVideo,
    File? cookies,
  }) => [
    if (cookies != null) ...['--cookies', cookies.path],
    '--no-playlist',
    '--no-mtime',
    '--newline',
    '--no-colors',
    '--ignore-config',
    // A failed subtitle (YouTube often answers 429) must not stop the
    // video and description from downloading.
    '--ignore-errors',
    '--socket-timeout',
    '30',
    '--retries',
    '3',
    '-o',
    p.join(dir.path, 'media.%(ext)s'),
    '-o',
    'thumbnail:${p.join(dir.path, 'thumb.%(ext)s')}',
    '-o',
    'subtitle:${p.join(dir.path, 'subs.%(ext)s')}',
    '--write-info-json',
    '--write-thumbnail',
    '--convert-thumbnails',
    'jpg',
    '--write-subs',
    '--write-auto-subs',
    '--sub-langs',
    subLangs,
    '--sub-format',
    'vtt/srt/best',
    '--convert-subs',
    'vtt',
    if (withVideo) ...[
      '-f',
      'bv*+ba/b',
      '-S',
      'res:$maxHeight,vcodec:h264,acodec:aac,ext:mp4:m4a',
      '--merge-output-format',
      'mp4',
      '--max-filesize',
      maxFileSize,
    ] else
      '--skip-download',
  ];

  static List<String> audioArgs(Directory dir) => [
    '--no-playlist',
    '--newline',
    '--no-colors',
    '--ignore-config',
    '--enable-file-urls',
    '-o',
    p.join(dir.path, 'audio.%(ext)s'),
    '-f',
    'ba/b',
    '-S',
    '+size,+br',
    '-x',
    '--audio-format',
    'mp3',
    '--postprocessor-args',
    'ExtractAudio:-ac 1 -ar 16000 -b:a 32k',
  ];

  static const _infoKeys = {
    'id', 'title', 'fulltitle', 'description', 'uploader', 'uploader_id', //
    'uploader_url', 'channel', 'channel_id', 'channel_url', 'creator',
    'timestamp', 'upload_date', 'duration', 'webpage_url', 'original_url',
    'extractor', 'extractor_key', 'tags', 'categories', 'view_count',
    'like_count', 'comment_count', 'repost_count', 'language', 'chapters',
    'width', 'height', 'ext', 'track', 'artist', 'album', 'location',
  };

  /// Info JSON without formats, signed CDN URLs and other bulk.
  static Map<String, Object?> trimInfo(Map<String, Object?> info) => {
    for (final e in info.entries)
      if (_infoKeys.contains(e.key) && e.value != null) e.key: e.value,
  };

  static const videoExt = {'.mp4', '.webm', '.mkv', '.mov', '.m4v'};
  static const imageExt = {'.jpg', '.jpeg', '.png', '.webp'};

  /// Collects what [fetchArgs] wrote into [dir].
  static VideoFetch collect(Directory dir) {
    Map<String, Object?>? info;
    File? video;
    File? thumb;
    final subs = <File>[];
    for (final f in dir.listSync().whereType<File>()) {
      final name = p.basename(f.path);
      final ext = p.extension(name).toLowerCase();
      if (name.endsWith('.info.json')) {
        final j = jsonDecode(f.readAsStringSync());
        if (j is Map) info = trimInfo(j.cast<String, Object?>());
      } else if (name.endsWith('.part') || name.endsWith('.ytdl')) {
        continue;
      } else if (name.startsWith('thumb') && imageExt.contains(ext)) {
        thumb = f;
      } else if (name.startsWith('subs') && ext == '.vtt') {
        subs.add(f);
      } else if (name.startsWith('media') && videoExt.contains(ext)) {
        video = f;
      }
    }
    if (info == null) {
      throw const DownloadFailed('yt-dlp wrote no metadata');
    }
    return VideoFetch(
      info: info,
      video: video,
      thumbnail: thumb,
      subtitles: subs..sort((a, b) => a.path.compareTo(b.path)),
    );
  }

  /// The subtitle in the video's own language when known, else the first
  /// one, preferring original auto captions (`*-orig`) over translations.
  static File? bestSubtitles(List<File> subs, String? language) {
    if (subs.isEmpty) return null;
    String lang(File f) => p.basename(f.path).split('.').reversed.elementAt(1);
    final byLang = language == null
        ? const <File>[]
        : subs.where((f) => lang(f).startsWith(language)).toList();
    final pool = byLang.isNotEmpty ? byLang : subs;
    return pool.firstWhere(
      (f) => lang(f).endsWith('-orig'),
      orElse: () => pool.first,
    );
  }

  /// Maps a yt-dlp error message to a typed error.
  static ProviderError classify(String message) {
    final m = message.toLowerCase();
    final last = message
        .split('\n')
        .lastWhere((l) => l.trim().isNotEmpty, orElse: () => message)
        .replaceFirst(RegExp(r'^ERROR:\s*'), '')
        .trim();
    if (m.contains('there is no video') ||
        m.contains('no video could be found') ||
        m.contains('no video formats found') ||
        m.contains('unsupported url') ||
        // A channel tab or page that is not a video (`[youtube:tab]`).
        RegExp(r'does not have an? .* tab').hasMatch(m)) {
      return DownloadFailed(last, noVideo: true);
    }
    if (m.contains('unable to download webpage') &&
            (m.contains('errno') || m.contains('timed out')) ||
        m.contains('temporary failure in name resolution') ||
        m.contains('network is unreachable') ||
        m.contains('connection reset')) {
      return NetworkError(last);
    }
    if (m.contains('http error 429') || m.contains('rate-limit')) {
      return QuotaExceeded(
        last,
        retryAt: DateTime.now().toUtc().add(const Duration(minutes: 30)),
      );
    }
    return DownloadFailed(last);
  }
}

/// yt-dlp on Android through [DownloaderHostApi].
class AndroidVideoDownloader implements VideoDownloader, DownloaderFlutterApi {
  AndroidVideoDownloader({DownloaderHostApi? api})
    : _api = api ?? DownloaderHostApi() {
    DownloaderFlutterApi.setUp(this);
  }

  final DownloaderHostApi _api;
  final _listeners = <String, void Function(double)>{};
  var _jobs = 0;

  /// yt-dlp is checked for updates at most this often.
  static const updateAfterHours = 72;

  @override
  bool get available => true;

  @override
  void onProgress(String jobId, double percent, int etaSeconds) =>
      _listeners[jobId]?.call(percent);

  @override
  Future<String> version() => _call(() => _api.prepare(updateAfterHours));

  @override
  Future<String> update() => _call(_api.update);

  @override
  Future<bool> isMetered() => _api.isMetered();

  @override
  Future<VideoFetch> fetch(
    String url,
    Directory dir, {
    required bool withVideo,
    File? cookies,
    void Function(double percent)? onProgress,
  }) async {
    await dir.create(recursive: true);
    await version();
    try {
      await _run(
        url,
        YtDlp.fetchArgs(dir, withVideo: withVideo, cookies: cookies),
        onProgress,
      );
    } on DownloadFailed catch (e) {
      // Partial success (e.g. only subtitles failed): keep what came.
      if (e.noVideo) rethrow;
      final got = _partial(dir, withVideo: withVideo);
      if (got == null) rethrow;
      return got;
    }
    return YtDlp.collect(dir);
  }

  static VideoFetch? _partial(Directory dir, {required bool withVideo}) {
    try {
      final v = YtDlp.collect(dir);
      return !withVideo || v.video != null ? v : null;
    } on DownloadFailed {
      return null;
    }
  }

  @override
  Future<File> audioForTranscript(
    String source,
    Directory dir, {
    void Function(double percent)? onProgress,
  }) async {
    await dir.create(recursive: true);
    await version();
    final url = source.startsWith('http')
        ? source
        : Uri.file(source).toString();
    await _run(url, YtDlp.audioArgs(dir), onProgress);
    final audio = File(p.join(dir.path, 'audio.mp3'));
    if (!audio.existsSync()) {
      throw const DownloadFailed('No audio track');
    }
    return audio;
  }

  Future<void> _run(
    String url,
    List<String> args,
    void Function(double)? onProgress,
  ) async {
    final job = 'job${_jobs++}';
    var last = DateTime.now();
    _listeners[job] = (pct) {
      last = DateTime.now();
      onProgress?.call(pct);
    };
    // yt-dlp prints a line at least every few seconds while it works; a
    // run that stays silent is stuck (a hung connection, a slow challenge)
    // and would block the queue forever.
    var timedOut = false;
    final started = DateTime.now();
    final watchdog = Timer.periodic(const Duration(seconds: 20), (_) {
      final now = DateTime.now();
      if (now.difference(last) > idleTimeout ||
          now.difference(started) > runTimeout) {
        timedOut = true;
        _api.cancel(job);
      }
    });
    try {
      await _call(() => _api.run(job, url, args));
    } on ProviderError {
      if (timedOut) throw const DownloadFailed(timeoutMessage);
      rethrow;
    } finally {
      watchdog.cancel();
      _listeners.remove(job);
    }
  }

  static const idleTimeout = Duration(minutes: 4);
  static const runTimeout = Duration(minutes: 45);
  static const timeoutMessage =
      'The download stopped responding and was cancelled';

  static Future<T> _call<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on PlatformException catch (e) {
      final message = e.message ?? e.code;
      if (e.code == 'ytdlp') throw YtDlp.classify(message);
      throw DownloadFailed(message);
    }
  }
}

/// No yt-dlp on this platform.
class NoVideoDownloader implements VideoDownloader {
  const NoVideoDownloader();

  @override
  bool get available => false;

  @override
  Future<String> version() async => '';

  @override
  Future<String> update() async => '';

  @override
  Future<bool> isMetered() async => false;

  @override
  Future<VideoFetch> fetch(
    String url,
    Directory dir, {
    required bool withVideo,
    File? cookies,
    void Function(double percent)? onProgress,
  }) => throw const DownloadFailed('Video download needs the Android app');

  @override
  Future<File> audioForTranscript(
    String source,
    Directory dir, {
    void Function(double percent)? onProgress,
  }) => throw const DownloadFailed('Audio extraction needs the Android app');
}
