import 'package:path/path.dart' as p;

/// One saved record: a typed view over `item.json` (schemas/item.schema.json).
///
/// The raw JSON map is kept as-is so fields this version does not know about
/// survive a read-modify-write cycle.
class Item {
  Item(this.json, {required this.dirPath});

  /// Decoded `item.json`.
  final Map<String, Object?> json;

  /// Absolute path of the item folder (`items/YYYY/MM/<id>/`).
  final String dirPath;

  String get id => json['id']! as String;
  DateTime get createdAt => DateTime.parse(json['createdAt']! as String);
  String get kind => json['kind']! as String;

  Map<String, Object?> get _source =>
      (json['source'] as Map?)?.cast<String, Object?>() ?? const {};
  String? get url => _source['url'] as String?;
  String? get canonicalUrl => _source['canonicalUrl'] as String? ?? url;
  String? get platform => _source['platform'] as String?;

  /// Title of the page or video, set by the `fetch` step.
  String? get sourceTitle => _source['title'] as String?;
  String? get author => _source['author'] as String?;
  DateTime? get publishedAt =>
      DateTime.tryParse(_source['publishedAt'] as String? ?? '');

  /// Length of the fetched video or audio.
  double? get durationSec => (_source['durationSec'] as num?)?.toDouble();

  String? get userNote => json['userNote'] as String?;

  Map<String, Object?> get _ai =>
      (json['ai'] as Map?)?.cast<String, Object?>() ?? const {};
  String? get aiTitle => _ai['title'] as String?;
  String? get aiSummary => _ai['summary'] as String?;

  /// Sections of a long item: heading and points (AI layer).
  List<({String heading, List<String> points})> get outline => [
    for (final o in (_ai['outline'] as List?) ?? const <Object?>[])
      if (o is Map && o['heading'] is String)
        (
          heading: o['heading'] as String,
          points: [
            for (final p in (o['points'] as List?) ?? const <Object?>[])
              if (p is String) p,
          ],
        ),
  ];

  List<String> get keyPoints =>
      (_ai['keyPoints'] as List?)?.cast<String>() ?? const <String>[];
  List<String> get tags =>
      (_ai['tags'] as List?)?.cast<String>() ?? const <String>[];

  bool get pinned => json['pinned'] == true;

  /// Saved with "Don't download": the fetch step keeps the preview and
  /// description only, until the user taps "Download video".
  bool get skipVideo => json['skipVideo'] == true;
  bool get deleted => json['deletedAt'] != null;

  /// Ids of projects (topics) the item belongs to.
  List<String> get projectIds => [
    for (final e in (json['projects'] as List?) ?? const <Object?>[])
      (e! as Map)['id']! as String,
  ];

  List<MediaFile> get media => [
    for (final e in (json['media'] as List?) ?? const <Object?>[])
      MediaFile.fromJson((e! as Map).cast<String, Object?>(), dirPath),
  ];

  Map<String, String> get status =>
      (json['status'] as Map?)?.cast<String, String>() ?? const {};

  /// Last error message per pipeline step.
  Map<String, String> get errors =>
      (json['errors'] as Map?)?.cast<String, String>() ?? const {};
}

/// A file stored in the item's `media/` folder.
class MediaFile {
  const MediaFile({
    required this.file,
    required this.sha256,
    required this.absolutePath,
    this.mime,
    this.bytes,
    this.role,
  });

  factory MediaFile.fromJson(Map<String, Object?> j, String dirPath) =>
      MediaFile(
        file: j['file']! as String,
        sha256: j['sha256']! as String,
        mime: j['mime'] as String?,
        bytes: (j['bytes'] as num?)?.toInt(),
        role: j['role'] as String?,
        absolutePath: p.join(dirPath, j['file']! as String),
      );

  final String file;
  final String sha256;
  final String? mime;
  final int? bytes;
  final String absolutePath;

  /// What `fetch` saved the file as: `video`, `audio`, `thumbnail`,
  /// `subtitles` or `image`. Null for files the user shared.
  final String? role;

  bool get fetched => role != null;
  bool get isSubtitles => role == 'subtitles' || extension == '.vtt';

  String get name => p.basename(file);
  String get extension => p.extension(file).toLowerCase();

  /// Files whose content is readable as plain text.
  bool get isText => textExtensions.contains(extension);

  bool get isImage => (mime ?? '').startsWith('image/');
  bool get isVideo => (mime ?? '').startsWith('video/');
  bool get isAudio => (mime ?? '').startsWith('audio/');
  bool get isPdf => extension == '.pdf' || mime == 'application/pdf';

  static const textExtensions = {
    '.md',
    '.markdown',
    '.txt',
    '.csv',
    '.json',
    '.html',
    '.htm',
    '.xml',
    '.yaml',
    '.yml',
    '.log',
  };
}

/// [Item] plus its readable text, loaded for the feed and search.
class ItemEntry {
  const ItemEntry(
    this.item,
    this.text, {
    this.fetched = '',
    this.transcript = '',
  });

  final Item item;

  /// Contents of `raw.txt`, or of the first text-like media file.
  final String text;

  /// Page text or video description saved by `fetch` (`content.md`).
  final String fetched;

  /// Plain text of `transcript.vtt`.
  final String transcript;

  /// Everything readable about the item, for search and AI.
  String get fullText => [
    text,
    fetched,
    transcript,
  ].where((s) => s.trim().isNotEmpty).join('\n\n');

  /// Title to show: AI title, otherwise derived from the content.
  String? get title {
    final ai = item.aiTitle;
    if (ai != null && ai.trim().isNotEmpty) return ai.trim();
    final fetchedTitle = item.sourceTitle?.trim();
    if (fetchedTitle != null && fetchedTitle.isNotEmpty) return fetchedTitle;
    final url = item.url;
    final trimmed = text.trim();
    if (url != null && (trimmed.isEmpty || trimmed == url)) {
      return _titleFromUrl(Uri.parse(url));
    }
    final media = item.media;
    if (media.isNotEmpty && trimmed.isEmpty) {
      return media.length == 1
          ? media.first.name
          : '${media.first.name} +${media.length - 1}';
    }
    if (media.isNotEmpty && media.first.isText) return media.first.name;
    return null;
  }

  /// Text preview without a duplicated URL-only body; for a bare link,
  /// the fetched description.
  String get preview {
    final t = text.trim();
    if (item.url != null && t == item.url) return _fetchedPreview;
    return t;
  }

  String get _fetchedPreview {
    // content.md starts with "# title"; the title is shown separately.
    final lines = fetched
        .split('\n')
        .where((l) => l.trim().isNotEmpty && !l.startsWith('# '))
        .take(6);
    return lines.join('\n').trim();
  }

  static String _titleFromUrl(Uri u) {
    final host = u.host.replaceFirst(RegExp(r'^www\.'), '');
    final segments = u.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return host;
    final last = Uri.decodeComponent(
      segments.last,
    ).replaceAll(RegExp(r'[-_]+'), ' ').replaceAll(RegExp(r'\.\w{2,5}$'), '');
    return last.length < 3 ? '$host/${segments.join('/')}' : '$host — $last';
  }
}
