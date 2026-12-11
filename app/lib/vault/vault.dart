import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../downloaders/detect.dart';
import 'board.dart';
import 'item.dart';
import 'project.dart';
import 'source.dart';
import 'vtt.dart';

/// `schemaVersion` written to `item.json`. v2 adds optional fields only
/// (`source.title`, `source.durationSec`, `source.language`, `media[].role`),
/// so v1 files are read as they are and upgraded on the next write.
///
/// v3 adds `ai.outline`; v4 adds `skipVideo` (saved with "Don't download").
const itemSchemaVersion = 4;

/// A file the `fetch` step downloaded into a staging folder.
class FetchedFile {
  const FetchedFile({
    required this.path,
    required this.name,
    required this.role,
    this.mime,
    this.durationSec,
  });

  final String path;

  /// File name inside `media/`, e.g. `video.mp4`.
  final String name;

  /// `video`, `audio`, `thumbnail`, `subtitles` or `image`.
  final String role;
  final String? mime;
  final double? durationSec;
}

/// Content handed to [Vault.createItem]: whatever came from Share, the
/// clipboard, the link field or the file picker.
class CaptureInput {
  const CaptureInput({
    this.text,
    this.files = const [],
    this.note,
    this.projectId,
    this.skipVideo = false,
  });

  /// Text or URL, stored verbatim in `raw.txt`.
  final String? text;

  /// Files to copy into `media/`.
  final List<CaptureFile> files;

  /// User's comment (`userNote`).
  final String? note;

  /// Topic chosen by hand; null means "Auto" (left to the classifier).
  final String? projectId;

  /// "Don't download": keep only the preview and description of a video
  /// link, never the video file itself.
  final bool skipVideo;

  bool get isEmpty => (text?.trim().isEmpty ?? true) && files.isEmpty;
}

/// A local file to copy into an item.
class CaptureFile {
  const CaptureFile({required this.path, required this.name, this.mime});

  final String path;
  final String name;
  final String? mime;
}

/// Outcome of [Vault.createItem].
sealed class CreateResult {
  const CreateResult(this.item);
  final Item item;
}

final class Created extends CreateResult {
  const Created(super.item);
}

/// The same canonical URL is already in the archive; nothing was written.
final class Duplicate extends CreateResult {
  const Duplicate(super.item);
}

/// Reads and writes the `Inbox/` folder (docs/data-model.md).
///
/// Every write goes to `*.tmp` first and is renamed into place, so a
/// half-written `item.json` is never visible to readers or to Syncthing.
class Vault {
  Vault(this.root, {String? deviceKind, DateTime Function()? clock})
    : deviceKind =
          deviceKind ?? (Platform.isAndroid || Platform.isIOS ? 'phone' : 'pc'),
      _clock = clock ?? DateTime.now;

  /// The `Inbox/` directory.
  final Directory root;

  /// `createdOn` value: `phone` or `pc`.
  final String deviceKind;

  final DateTime Function() _clock;
  static const _uuid = Uuid();
  static const _steps = [
    'fetch',
    'transcribe',
    'ocr',
    'enrich',
    'classify',
    'chunk',
    'embed',
  ];

  String get _itemsDir => p.join(root.path, 'items');
  String get _projectsDir => p.join(root.path, 'projects');
  String get _trashDir => p.join(root.path, 'trash');
  String get _sourcesDir => p.join(root.path, 'sources');
  String get _boardsDir => p.join(root.path, 'boards');

  String _now() => _clock().toUtc().toIso8601String();

  // ---------------------------------------------------------------- items

  /// Saves [input] as a new item with every pipeline step `pending`.
  ///
  /// Returns [Duplicate] without writing when the canonical URL of a bare
  /// link is already archived.
  Future<CreateResult> createItem(CaptureInput input) async {
    if (input.isEmpty) {
      throw ArgumentError('Nothing to save: no text and no files.');
    }
    final text = input.text?.trim() ?? '';
    final url = text.isEmpty ? null : firstUrl(text);
    final canonical = url == null ? null : canonicalizeUrl(url);

    if (canonical != null && input.files.isEmpty && isBareUrl(text)) {
      final existing = await findByUrl(canonical.toString());
      if (existing != null) return Duplicate(existing);
    }

    final now = _now();
    final createdAt = _clock().toUtc();
    final id = _uuid.v7();
    final dir = Directory(
      p.join(
        _itemsDir,
        createdAt.year.toString().padLeft(4, '0'),
        createdAt.month.toString().padLeft(2, '0'),
        id,
      ),
    );
    await dir.create(recursive: true);

    final media = <Map<String, Object?>>[];
    if (input.files.isNotEmpty) {
      final mediaDir = Directory(p.join(dir.path, 'media'));
      await mediaDir.create();
      final used = <String>{};
      for (final f in input.files) {
        final name = _uniqueName(_safeName(f.name), used);
        final target = File(p.join(mediaDir.path, name));
        await File(f.path).copy(target.path);
        final bytes = await target.length();
        final digest = await sha256.bind(target.openRead()).first;
        media.add({
          'file': 'media/$name',
          'sha256': digest.toString(),
          'mime': ?(f.mime ?? _mimeFor(name)),
          'bytes': bytes,
        });
      }
    }

    if (text.isNotEmpty) {
      await _writeAtomic(File(p.join(dir.path, 'raw.txt')), text);
    }

    final detected = url == null ? null : detectSource(url);
    final kind = _kindFor(text: text, media: media, detected: detected);
    final hasAv = media.any((m) {
      final mime = (m['mime'] as String?) ?? '';
      return mime.startsWith('video/') || mime.startsWith('audio/');
    });

    final note = input.note?.trim();
    final json = <String, Object?>{
      'schemaVersion': itemSchemaVersion,
      'id': id,
      'createdAt': now,
      'createdOn': deviceKind,
      'kind': kind,
      if (url != null)
        'source': {
          'platform': detected!.platform,
          'url': url.toString(),
          if (canonical.toString() != url.toString())
            'canonicalUrl': canonical.toString(),
        }
      else if (kind == 'answer')
        'source': {'platform': 'ai_chat'},
      if (note != null && note.isNotEmpty) 'userNote': note,
      'status': {
        for (final s in _steps) s: 'pending',
        // Nothing to download or to listen to.
        if (url == null) 'fetch': 'skipped',
        if (url == null && !hasAv) 'transcribe': 'skipped',
      },
      if (media.isNotEmpty) 'media': media,
      if (input.projectId != null)
        'projects': [
          {'id': input.projectId, 'primary': true, 'by': 'user'},
        ],
      if (input.skipVideo && url != null) 'skipVideo': true,
      'pinned': false,
      'fields': {
        if (note != null && note.isNotEmpty) 'userNote': now,
        if (input.projectId != null) 'projects': now,
      },
      'deletedAt': null,
    };
    await _writeJson(File(p.join(dir.path, 'item.json')), json);
    return Created(Item(json, dirPath: dir.path));
  }

  /// All items that are not deleted, newest first, with their text.
  Future<List<ItemEntry>> listItems() async {
    final dir = Directory(_itemsDir);
    if (!dir.existsSync()) return [];
    final entries = <ItemEntry>[];
    await for (final f in dir.list(recursive: true, followLinks: false)) {
      if (f is! File || p.basename(f.path) != 'item.json') continue;
      final item = await _readItemFile(f);
      if (item == null || item.deleted) continue;
      entries.add(await _entry(item));
    }
    entries.sort((a, b) {
      final byTime = b.item.createdAt.compareTo(a.item.createdAt);
      return byTime != 0 ? byTime : b.item.id.compareTo(a.item.id);
    });
    return entries;
  }

  /// Reads one item by id, or null.
  Future<Item?> readItem(String id) async {
    final dir = await _findItemDir(id);
    if (dir == null) return null;
    return _readItemFile(File(p.join(dir, 'item.json')));
  }

  /// First non-deleted item whose canonical URL equals [canonicalUrl].
  Future<Item?> findByUrl(String canonicalUrl) async {
    for (final e in await listItems()) {
      final u = e.item.canonicalUrl;
      if (u != null &&
          canonicalizeUrl(Uri.parse(u)).toString() == canonicalUrl) {
        return e.item;
      }
    }
    return null;
  }

  /// Sets top-level [changes] and stamps `fields.<name>` with now.
  Future<Item> updateItem(String id, Map<String, Object?> changes) async {
    final dir = await _findItemDir(id);
    if (dir == null) throw StateError('Item $id not found');
    final file = File(p.join(dir, 'item.json'));
    final item = (await _readItemFile(file))!;
    final json = Map<String, Object?>.of(item.json);
    final now = _now();
    final fields = Map<String, Object?>.of(
      (json['fields'] as Map?)?.cast<String, Object?>() ?? const {},
    );
    changes.forEach((k, v) {
      json[k] = v;
      fields[k] = now;
    });
    json['fields'] = fields;
    // v1 → v2 only added optional fields: upgrading is just the number.
    json['schemaVersion'] = itemSchemaVersion;
    await _writeJson(file, json);
    return Item(json, dirPath: dir);
  }

  /// Sets pipeline [step] to [state] (with the last [error], if any) and
  /// any extra top-level [changes], in one write.
  ///
  /// [otherSteps] sets more step states in the same write, e.g. sends
  /// `enrich` back to `pending` when new content arrived.
  Future<Item> setStep(
    String id,
    String step,
    String state, {
    String? error,
    Map<String, Object?> changes = const {},
    Map<String, String> otherSteps = const {},
  }) async {
    final item = await readItem(id);
    if (item == null) throw StateError('Item $id not found');
    final errors = Map<String, Object?>.of(
      (item.json['errors'] as Map?)?.cast<String, Object?>() ?? const {},
    );
    error == null ? errors.remove(step) : errors[step] = error;
    return updateItem(id, {
      ...changes,
      'status': {...item.status, ...otherSteps, step: state},
      'errors': errors,
    });
  }

  /// Reads one item with its texts, or null.
  Future<ItemEntry?> readEntry(String id) async {
    final item = await readItem(id);
    return item == null ? null : _entry(item);
  }

  /// Stores what the `fetch` step got: files moved from a staging folder
  /// into `media/` (never overwriting the user's files), the readable text
  /// as `content.md`, trimmed metadata as `source.info.json`, and
  /// [source] fields merged into `item.source`. Marks `fetch` done.
  Future<Item> saveFetched(
    String id, {
    List<FetchedFile> files = const [],
    String? content,
    Map<String, Object?>? info,
    Map<String, Object?> source = const {},
    String? kind,
  }) async {
    final item = await readItem(id);
    if (item == null) throw StateError('Item $id not found');
    final media = [
      for (final e in (item.json['media'] as List?) ?? const <Object?>[])
        (e! as Map).cast<String, Object?>(),
    ];
    if (files.isNotEmpty) {
      final mediaDir = Directory(p.join(item.dirPath, 'media'));
      await mediaDir.create(recursive: true);
      final used = {
        for (final m in media) p.basename(m['file']! as String).toLowerCase(),
      };
      final roles = {for (final m in media) m['role']};
      final hashes = {for (final m in media) m['sha256']};
      for (final f in files) {
        final staged = File(f.path);
        final digest = (await sha256.bind(staged.openRead()).first).toString();
        // Downloading again adds only what is missing (e.g. the video);
        // files already saved stay as they are. A post has many pictures:
        // those are told apart by their content.
        final seen = f.role == 'image'
            ? hashes.contains(digest)
            : roles.contains(f.role);
        if (seen) {
          if (staged.existsSync()) await staged.delete();
          continue;
        }
        roles.add(f.role);
        hashes.add(digest);
        final name = _uniqueName(_safeName(f.name), used);
        final target = File(p.join(mediaDir.path, name));
        await _moveFile(staged, target);
        media.add({
          'file': 'media/$name',
          'sha256': digest,
          'mime': ?(f.mime ?? _mimeFor(name)),
          'bytes': await target.length(),
          'role': f.role,
          'durationSec': ?f.durationSec,
        });
      }
    }
    if (content != null && content.trim().isNotEmpty) {
      await _writeAtomic(
        File(p.join(item.dirPath, 'content.md')),
        '${content.trim()}\n',
      );
    }
    final infoFile = File(p.join(item.dirPath, 'source.info.json'));
    if (info != null && !infoFile.existsSync()) {
      await _writeJson(infoFile, info);
    }
    final mergedSource = {
      ...?(item.json['source'] as Map?)?.cast<String, Object?>(),
      for (final e in source.entries)
        if (e.value != null) e.key: e.value,
    };
    return setStep(
      id,
      'fetch',
      'done',
      changes: {
        if (media.isNotEmpty) 'media': media,
        'source': mergedSource,
        'kind': ?kind,
      },
      otherSteps: _reopen(item, 'enrich'),
    );
  }

  /// Writes `transcript.vtt` (a derived layer, replaced on every run) and
  /// marks `transcribe` done; a finished `enrich` runs again with it.
  Future<Item> saveTranscript(String id, String vtt, {String? language}) async {
    final item = await readItem(id);
    if (item == null) throw StateError('Item $id not found');
    await _writeAtomic(File(p.join(item.dirPath, 'transcript.vtt')), vtt);
    return setStep(
      id,
      'transcribe',
      'done',
      changes: {
        if (language != null)
          'source': {
            ...?(item.json['source'] as Map?)?.cast<String, Object?>(),
            'language': language,
          },
      },
      otherSteps: _reopen(item, 'enrich'),
    );
  }

  /// [step] back to `pending` when it already ran on older content.
  static Map<String, String> _reopen(Item item, String step) =>
      item.status[step] == 'done' ? {step: 'pending'} : const {};

  static Future<void> _moveFile(File from, File to) async {
    try {
      await from.rename(to.path);
    } on FileSystemException {
      // Across file systems (app cache → shared storage).
      await from.copy(to.path);
      await from.delete();
    }
  }

  Future<Item> setPinned(String id, {required bool pinned}) =>
      updateItem(id, {'pinned': pinned});

  /// Replaces the item's topics with [projectIds], marked as chosen by the user.
  Future<Item> setProjects(String id, List<String> projectIds) =>
      updateItem(id, {
        'projects': [
          for (var i = 0; i < projectIds.length; i++)
            {'id': projectIds[i], 'primary': i == 0, 'by': 'user'},
        ],
      });

  /// Soft delete: sets `deletedAt` and moves the folder into `trash/`.
  Future<void> deleteItem(String id) async {
    final item = await updateItem(id, {'deletedAt': _now()});
    final target = Directory(p.join(_trashDir, item.id));
    await target.parent.create(recursive: true);
    await Directory(item.dirPath).rename(target.path);
  }

  // ----------------------------------------------------------------- trash

  /// Items in `trash/`, most recently deleted first.
  Future<List<ItemEntry>> listTrash() async {
    final dir = Directory(_trashDir);
    if (!dir.existsSync()) return [];
    final out = <ItemEntry>[];
    await for (final d in dir.list()) {
      if (d is! Directory) continue;
      final item = await _readItemFile(File(p.join(d.path, 'item.json')));
      if (item != null) out.add(await _entry(item));
    }
    out.sort((a, b) => _deletedAt(b.item).compareTo(_deletedAt(a.item)));
    return out;
  }

  /// Moves an item back from `trash/` to `items/YYYY/MM/` and clears
  /// `deletedAt`.
  Future<void> restoreItem(String id) async {
    final from = Directory(p.join(_trashDir, id));
    final item = await _readItemFile(File(p.join(from.path, 'item.json')));
    if (item == null) throw StateError('Item $id is not in the trash');
    final created = item.createdAt.toUtc();
    final target = Directory(
      p.join(
        _itemsDir,
        created.year.toString().padLeft(4, '0'),
        created.month.toString().padLeft(2, '0'),
        id,
      ),
    );
    await target.parent.create(recursive: true);
    await from.rename(target.path);
    await updateItem(id, {'deletedAt': null});
  }

  /// Deletes an item from `trash/` for good.
  Future<void> purgeItem(String id) async {
    final dir = Directory(p.join(_trashDir, id));
    if (dir.existsSync()) await dir.delete(recursive: true);
  }

  /// Deletes everything in `trash/`, or only items deleted before
  /// [olderThan]. Returns how many were removed.
  Future<int> emptyTrash({DateTime? olderThan}) async {
    var removed = 0;
    for (final e in await listTrash()) {
      if (olderThan != null && !_deletedAt(e.item).isBefore(olderThan)) {
        continue;
      }
      await purgeItem(e.item.id);
      removed++;
    }
    return removed;
  }

  /// Purges items that have been in the trash for more than [days] days.
  Future<int> purgeExpiredTrash({int days = 30}) =>
      emptyTrash(olderThan: _clock().toUtc().subtract(Duration(days: days)));

  static DateTime _deletedAt(Item item) =>
      DateTime.tryParse(item.json['deletedAt'] as String? ?? '') ??
      item.createdAt;

  // ---------------------------------------------------------------- boards

  /// The moodboard layout of a topic; empty when none was saved yet.
  Future<Board> readBoard(String topicId) async {
    final f = File(p.join(_boardsDir, '${_safeName(topicId)}.json'));
    if (!f.existsSync()) return Board(topicId: topicId);
    try {
      final j = jsonDecode(await f.readAsString());
      if (j is Map<String, Object?>) return Board.fromJson(topicId, j);
    } on FormatException {
      // A broken file (e.g. a sync conflict): start from an empty layout.
    }
    return Board(topicId: topicId);
  }

  Future<void> writeBoard(Board board) async {
    final dir = Directory(_boardsDir);
    await dir.create(recursive: true);
    await _writeJson(
      File(p.join(dir.path, '${_safeName(board.topicId)}.json')),
      board.toJson(_now()),
    );
  }

  // -------------------------------------------------------------- projects

  Future<List<Project>> listProjects() async {
    final dir = Directory(_projectsDir);
    if (!dir.existsSync()) return [];
    final out = <Project>[];
    await for (final f in dir.list()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      try {
        final j = jsonDecode(await f.readAsString());
        if (j is Map<String, Object?>) out.add(Project(j));
      } on FormatException {
        continue;
      }
    }
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  }

  /// Creates `projects/<slug>.json`. The slug is derived from [name].
  Future<Project> createProject(
    String name, {
    String description = '',
    bool localOnly = false,
  }) async {
    final dir = Directory(_projectsDir);
    await dir.create(recursive: true);
    var slug = slugify(name);
    if (slug.isEmpty) slug = 'topic';
    var candidate = slug;
    for (
      var i = 2;
      File(p.join(dir.path, '$candidate.json')).existsSync();
      i++
    ) {
      candidate = '$slug-$i';
    }
    final json = <String, Object?>{
      'schemaVersion': 1,
      'id': candidate,
      'name': name.trim(),
      'description': description.trim(),
      'localOnly': localOnly,
      'archived': false,
      'fields': {'name': _now(), 'description': _now(), 'localOnly': _now()},
    };
    await _writeJson(File(p.join(dir.path, '$candidate.json')), json);
    return Project(json);
  }

  // -------------------------------------------------------------- sources

  /// News and search sources from `sources/*.json`, by name.
  Future<List<Source>> listSources() async {
    final dir = Directory(_sourcesDir);
    if (!dir.existsSync()) return const [];
    final out = <Source>[];
    await for (final f in dir.list()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      try {
        final j = jsonDecode(await f.readAsString());
        if (j is Map && j['id'] is String && j['type'] is String) {
          out.add(Source(j.cast<String, Object?>()));
        }
      } on FormatException {
        continue;
      }
    }
    return out
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Adds a source; the id is made from type and handle.
  Future<Source> addSource({
    required String type,
    required String handle,
    String? name,
    String about = '',
  }) async {
    final dir = Directory(_sourcesDir);
    await dir.create(recursive: true);
    var slug = slugify('$type-$handle');
    if (slug.isEmpty) slug = 'source';
    var id = slug;
    for (var i = 2; File(p.join(dir.path, '$id.json')).existsSync(); i++) {
      id = '$slug-$i';
    }
    final now = _now();
    final json = <String, Object?>{
      'schemaVersion': 1,
      'id': id,
      'type': type,
      'handle': handle.trim(),
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      'about': about.trim(),
      'access': 'free',
      'watch': 'daily',
      'trust': 2,
      'fields': {'watch': now, 'about': now},
    };
    await _writeJson(File(p.join(dir.path, '$id.json')), json);
    return Source(json);
  }

  Future<Source> updateSource(String id, Map<String, Object?> changes) async {
    final f = File(p.join(_sourcesDir, '$id.json'));
    if (!f.existsSync()) throw StateError('Source $id not found');
    final json = Map<String, Object?>.of(
      (jsonDecode(await f.readAsString()) as Map).cast<String, Object?>(),
    );
    final now = _now();
    final fields = Map<String, Object?>.of(
      (json['fields'] as Map?)?.cast<String, Object?>() ?? const {},
    );
    changes.forEach((k, v) {
      json[k] = v;
      fields[k] = now;
    });
    json['fields'] = fields;
    await _writeJson(f, json);
    return Source(json);
  }

  Future<void> deleteSource(String id) async {
    final f = File(p.join(_sourcesDir, '$id.json'));
    if (f.existsSync()) await f.delete();
  }

  /// Writes an AI layer file next to `item.json`, e.g. `factcheck.json`.
  /// The original (`raw.txt`, `media/`) is never touched.
  Future<void> writeItemLayer(
    String id,
    String name,
    Map<String, Object?> json,
  ) async {
    if (!_layers.contains(name)) throw ArgumentError('Unknown layer $name');
    final dir = await _findItemDir(id);
    if (dir == null) throw StateError('Item $id not found');
    await _writeJson(File(p.join(dir, name)), json);
  }

  /// Reads an AI layer file, or null when there is none.
  Future<Map<String, Object?>?> readItemLayer(String id, String name) async {
    final dir = await _findItemDir(id);
    if (dir == null) return null;
    final f = File(p.join(dir, name));
    if (!f.existsSync()) return null;
    try {
      final j = jsonDecode(await f.readAsString());
      return j is Map ? j.cast<String, Object?>() : null;
    } on FormatException {
      return null;
    }
  }

  static const _layers = {'factcheck.json'};

  /// Sets top-level [changes] of `projects/<id>.json`, stamping `fields`.
  Future<Project> updateProject(String id, Map<String, Object?> changes) async {
    final f = File(p.join(_projectsDir, '$id.json'));
    if (!f.existsSync()) throw StateError('Topic $id not found');
    final json = Map<String, Object?>.of(
      (jsonDecode(await f.readAsString()) as Map).cast<String, Object?>(),
    );
    final now = _now();
    final fields = Map<String, Object?>.of(
      (json['fields'] as Map?)?.cast<String, Object?>() ?? const {},
    );
    changes.forEach((k, v) {
      json[k] = v;
      fields[k] = now;
    });
    json['fields'] = fields;
    await _writeJson(f, json);
    return Project(json);
  }

  /// Private topic: its items are never sent to AI APIs.
  Future<Project> setProjectLocalOnly(String id, {required bool localOnly}) =>
      updateProject(id, {'localOnly': localOnly});

  // --------------------------------------------------------------- helpers

  Future<String?> _findItemDir(String id) async {
    final trashed = Directory(p.join(_trashDir, id));
    if (trashed.existsSync()) return trashed.path;
    final dir = Directory(_itemsDir);
    if (!dir.existsSync()) return null;
    await for (final f in dir.list(recursive: true, followLinks: false)) {
      if (f is Directory && p.basename(f.path) == id) return f.path;
    }
    return null;
  }

  Future<Item?> _readItemFile(File f) async {
    try {
      final j = jsonDecode(await f.readAsString());
      if (j is! Map<String, Object?>) return null;
      return Item(j, dirPath: f.parent.path);
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  Future<ItemEntry> _entry(Item item) async {
    Future<String> read(String name, int max) async {
      final f = File(p.join(item.dirPath, name));
      if (!f.existsSync()) return '';
      final bytes = await f
          .openRead(0, max)
          .fold<List<int>>(<int>[], (acc, chunk) => acc..addAll(chunk));
      return utf8.decode(bytes, allowMalformed: true);
    }

    final vtt = await read('transcript.vtt', 2 * 1024 * 1024);
    final spoken = vtt.isEmpty ? '' : vttToText(vtt);
    return ItemEntry(
      item,
      await _readText(item),
      fetched: await read('content.md', 256 * 1024),
      // Older transcripts of music ("Ah", "you") are not shown or used.
      transcript: hasSpeech(spoken) ? spoken : '',
    );
  }

  /// `raw.txt`, else the first text-like media file (capped at 64 KB).
  Future<String> _readText(Item item) async {
    final raw = File(p.join(item.dirPath, 'raw.txt'));
    if (raw.existsSync()) return raw.readAsString();
    for (final m in item.media) {
      if (!m.isText) continue;
      final f = File(m.absolutePath);
      if (!f.existsSync()) continue;
      final bytes = await f
          .openRead(0, 64 * 1024)
          .fold<List<int>>(<int>[], (acc, chunk) => acc..addAll(chunk));
      return utf8.decode(bytes, allowMalformed: true);
    }
    return '';
  }

  Future<void> _writeJson(File f, Map<String, Object?> json) =>
      _writeAtomic(f, '${const JsonEncoder.withIndent('  ').convert(json)}\n');

  Future<void> _writeAtomic(File f, String content) async {
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(content, flush: true);
    await tmp.rename(f.path);
  }

  static String _kindFor({
    required String text,
    required List<Map<String, Object?>> media,
    required DetectedSource? detected,
  }) {
    if (media.isNotEmpty) {
      final mimes = media.map((m) => (m['mime'] as String?) ?? '').toList();
      if (mimes.every((m) => m.startsWith('image/'))) return 'image';
      if (mimes.every((m) => m.startsWith('video/'))) return 'video';
      if (mimes.every((m) => m.startsWith('audio/'))) return 'audio';
      return 'file';
    }
    if (detected != null && isBareUrl(text)) {
      return detected.platform == 'web' ? 'link' : detected.kind;
    }
    if (detected?.platform == 'ai_chat') return 'answer';
    return 'text';
  }

  static String _safeName(String name) {
    final base = p
        .basename(name)
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_');
    return base.isEmpty ? 'file' : base;
  }

  static String _uniqueName(String name, Set<String> used) {
    var candidate = name;
    final stem = p.basenameWithoutExtension(name);
    final ext = p.extension(name);
    for (var i = 2; used.contains(candidate.toLowerCase()); i++) {
      candidate = '$stem-$i$ext';
    }
    used.add(candidate.toLowerCase());
    return candidate;
  }

  static String? _mimeFor(String name) => const {
    '.pdf': 'application/pdf',
    '.md': 'text/markdown',
    '.markdown': 'text/markdown',
    '.txt': 'text/plain',
    '.csv': 'text/csv',
    '.json': 'application/json',
    '.html': 'text/html',
    '.htm': 'text/html',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.png': 'image/png',
    '.webp': 'image/webp',
    '.gif': 'image/gif',
    '.heic': 'image/heic',
    '.mp4': 'video/mp4',
    '.mov': 'video/quicktime',
    '.webm': 'video/webm',
    '.mp3': 'audio/mpeg',
    '.m4a': 'audio/mp4',
    '.ogg': 'audio/ogg',
    '.opus': 'audio/opus',
    '.mkv': 'video/x-matroska',
    '.vtt': 'text/vtt',
    '.docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    '.epub': 'application/epub+zip',
  }[p.extension(name).toLowerCase()];
}

/// Lowercase ASCII/Cyrillic-transliterated slug for project ids.
String slugify(String input) {
  const translit = {
    'а': 'a',
    'б': 'b',
    'в': 'v',
    'г': 'h',
    'ґ': 'g',
    'д': 'd',
    'е': 'e',
    'є': 'ie',
    'ж': 'zh',
    'з': 'z',
    'и': 'y',
    'і': 'i',
    'ї': 'i',
    'й': 'i',
    'к': 'k',
    'л': 'l',
    'м': 'm',
    'н': 'n',
    'о': 'o',
    'п': 'p',
    'р': 'r',
    'с': 's',
    'т': 't',
    'у': 'u',
    'ф': 'f',
    'х': 'kh',
    'ц': 'ts',
    'ч': 'ch',
    'ш': 'sh',
    'щ': 'shch',
    'ь': '',
    'ю': 'iu',
    'я': 'ia',
    'ё': 'e',
    'ы': 'y',
    'э': 'e',
    'ъ': '',
  };
  final buf = StringBuffer();
  for (final ch in input.toLowerCase().split('')) {
    buf.write(translit[ch] ?? ch);
  }
  return buf
      .toString()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}
