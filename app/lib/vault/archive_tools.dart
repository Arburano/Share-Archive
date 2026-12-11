import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

/// Whole-folder operations on `Inbox/`: backups, moving the archive,
/// Syncthing ignore file. Nothing here overwrites an existing item.
abstract final class ArchiveTools {
  /// Content of `.stignore` (docs/sync.md).
  static const stignore = '''
// Share Archive: local caches and temporary files
.cache
*.tmp
*.partial
''';

  /// Writes `.stignore` into [inbox].
  static Future<File> writeStignore(Directory inbox) =>
      File(p.join(inbox.path, '.stignore')).writeAsString(stignore);

  /// Zips [inbox] into [zipPath] (without temporary files).
  static Future<File> createBackup(Directory inbox, String zipPath) async {
    final encoder = ZipFileEncoder()..create(zipPath);
    await for (final e in inbox.list(recursive: true, followLinks: false)) {
      if (e is! File || e.path.endsWith('.tmp')) continue;
      final rel = p.relative(e.path, from: inbox.path);
      await encoder.addFile(e, p.posix.joinAll(p.split(rel)));
    }
    await encoder.close();
    return File(zipPath);
  }

  /// File name for a backup made at [now]: `share-archive-20261206-1405.zip`.
  static String backupName(DateTime now) {
    String two(int v) => v.toString().padLeft(2, '0');
    final l = now.toLocal();
    return 'share-archive-${l.year}${two(l.month)}${two(l.day)}'
        '-${two(l.hour)}${two(l.minute)}.zip';
  }

  /// Extracts [zipPath] next to [inbox] and merges it in.
  /// Returns how many items were added.
  static Future<int> restoreBackup(String zipPath, Directory inbox) async {
    final tmp = await Directory.systemTemp.createTemp('sa-restore');
    try {
      await extractFileToDisk(zipPath, tmp.path);
      // Accept both a zip of the folder contents and a zip of `Inbox/`.
      var root = tmp;
      if (!Directory(p.join(root.path, 'items')).existsSync()) {
        final nested = Directory(p.join(tmp.path, 'Inbox'));
        if (nested.existsSync()) root = nested;
      }
      if (!Directory(p.join(root.path, 'items')).existsSync() &&
          !Directory(p.join(root.path, 'projects')).existsSync()) {
        throw const FormatException('This file is not a Share Archive backup.');
      }
      return await mergeInto(root, inbox);
    } finally {
      await tmp.delete(recursive: true);
    }
  }

  /// Copies items, topics and trash from [from] into [to], skipping item
  /// folders and topic files that already exist there. Returns how many
  /// item folders were copied.
  static Future<int> mergeInto(Directory from, Directory to) async {
    await to.create(recursive: true);
    var copied = 0;
    for (final section in ['items', 'trash']) {
      final src = Directory(p.join(from.path, section));
      if (!src.existsSync()) continue;
      await for (final f in src.list(recursive: true, followLinks: false)) {
        if (f is! File || p.basename(f.path) != 'item.json') continue;
        final itemDir = f.parent;
        final rel = p.relative(itemDir.path, from: from.path);
        final target = Directory(p.join(to.path, rel));
        if (target.existsSync() || _existsAnywhere(to, p.basename(rel))) {
          continue;
        }
        await _copyDir(itemDir, target);
        copied++;
      }
    }
    final projects = Directory(p.join(from.path, 'projects'));
    if (projects.existsSync()) {
      final target = Directory(p.join(to.path, 'projects'));
      await target.create(recursive: true);
      await for (final f in projects.list()) {
        if (f is! File) continue;
        final dest = File(p.join(target.path, p.basename(f.path)));
        if (!dest.existsSync()) await f.copy(dest.path);
      }
    }
    return copied;
  }

  /// True when an item with [id] is already in `items/**` or `trash/`.
  static bool _existsAnywhere(Directory inbox, String id) {
    if (Directory(p.join(inbox.path, 'trash', id)).existsSync()) return true;
    final items = Directory(p.join(inbox.path, 'items'));
    if (!items.existsSync()) return false;
    for (final year in items.listSync().whereType<Directory>()) {
      for (final month in year.listSync().whereType<Directory>()) {
        if (Directory(p.join(month.path, id)).existsSync()) return true;
      }
    }
    return false;
  }

  static Future<void> _copyDir(Directory from, Directory to) async {
    await to.create(recursive: true);
    await for (final e in from.list(recursive: true, followLinks: false)) {
      final rel = p.relative(e.path, from: from.path);
      if (e is Directory) {
        await Directory(p.join(to.path, rel)).create(recursive: true);
      } else if (e is File && !e.path.endsWith('.tmp')) {
        final dest = File(p.join(to.path, rel));
        await dest.parent.create(recursive: true);
        await e.copy(dest.path);
      }
    }
  }

  /// True when files can be created in [dir].
  static Future<bool> isWritable(Directory dir) async {
    try {
      await dir.create(recursive: true);
      final probe = File(p.join(dir.path, '.share-archive-probe.tmp'));
      await probe.writeAsString('ok');
      await probe.delete();
      return true;
    } on FileSystemException {
      return false;
    }
  }
}
