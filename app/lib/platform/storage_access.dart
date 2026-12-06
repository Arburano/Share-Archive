import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';

/// Access to shared folders for `Inbox/` (docs/data-model.md, ADR-0008).
///
/// Android: the archive must be a real folder Syncthing can see, so the app
/// asks for "All files access" (MANAGE_EXTERNAL_STORAGE) and works with plain
/// paths. Windows: any folder the user picks.
abstract final class StorageAccess {
  /// Asks for the permission a shared folder needs. True when granted.
  static Future<bool> ensureSharedAccess() async {
    if (!Platform.isAndroid) return true;
    if (await Permission.manageExternalStorage.isGranted) return true;
    if (await Permission.manageExternalStorage.request().isGranted) {
      return true;
    }
    // Android 10 and older have no "All files access"; storage is enough.
    return Permission.storage.request().isGranted;
  }

  /// Suggested shared location of `Inbox/`.
  static String defaultSharedPath() {
    if (Platform.isAndroid) {
      return '/storage/emulated/0/Documents/ShareArchive/Inbox';
    }
    final home =
        Platform.environment['USERPROFILE'] ??
        Platform.environment['HOME'] ??
        Directory.current.path;
    return p.join(home, 'ShareArchive', 'Inbox');
  }

  /// Lets the user pick a folder; returns its absolute path or null.
  static Future<String?> pickFolder() async {
    final uri = await FilePicker.pickDirectory();
    return uri == null ? null : uriToPath(uri);
  }

  /// `file:` URIs → path; Android external-storage tree URIs
  /// (`content://com.android.externalstorage.documents/tree/primary:Docs`)
  /// → `/storage/emulated/0/Docs`. Other providers cannot be used as paths.
  static String? uriToPath(Uri uri) {
    if (uri.scheme == 'file') return uri.toFilePath();
    if (uri.scheme != 'content' ||
        uri.host != 'com.android.externalstorage.documents') {
      return null;
    }
    final segments = uri.pathSegments;
    final i = segments.indexOf('tree');
    if (i < 0 || i + 1 >= segments.length) return null;
    final docId = Uri.decodeComponent(segments[i + 1]);
    final colon = docId.indexOf(':');
    if (colon < 0) return null;
    final volume = docId.substring(0, colon);
    final rel = docId.substring(colon + 1);
    final base = volume == 'primary'
        ? '/storage/emulated/0'
        : '/storage/$volume';
    return rel.isEmpty ? base : '$base/$rel';
  }
}
