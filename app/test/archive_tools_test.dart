import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:share_archive/platform/storage_access.dart';
import 'package:share_archive/vault/archive_tools.dart';
import 'package:share_archive/vault/vault.dart';

void main() {
  late Directory tmp;
  late Directory inbox;
  var now = DateTime.utc(2026, 12, 6, 10);
  Vault vault() => Vault(inbox, deviceKind: 'phone', clock: () => now);

  setUp(() async {
    now = DateTime.utc(2026, 12, 6, 10);
    tmp = await Directory.systemTemp.createTemp('tools_test');
    inbox = Directory(p.join(tmp.path, 'Inbox'));
    await inbox.create();
  });

  tearDown(() => tmp.delete(recursive: true));

  test('trash: list, restore, purge expired', () async {
    final a = (await vault().createItem(const CaptureInput(text: 'a'))).item;
    final b = (await vault().createItem(const CaptureInput(text: 'b'))).item;
    await vault().deleteItem(a.id);
    now = now.add(const Duration(days: 10));
    await vault().deleteItem(b.id);

    expect((await vault().listTrash()).map((e) => e.item.id), [b.id, a.id]);

    await vault().restoreItem(b.id);
    final live = await vault().listItems();
    expect(live.single.item.id, b.id);
    expect(live.single.item.deleted, isFalse);

    now = now.add(const Duration(days: 25)); // a: 35 days in the trash
    expect(await vault().purgeExpiredTrash(), 1);
    expect(await vault().listTrash(), isEmpty);
  });

  test('backup round-trip restores only missing items and topics', () async {
    final kept = (await vault().createItem(
      const CaptureInput(text: 'kept'),
    )).item;
    final lost = (await vault().createItem(
      const CaptureInput(text: 'lost'),
    )).item;
    await vault().createProject('Ideas');
    final zip = await ArchiveTools.createBackup(
      inbox,
      p.join(tmp.path, ArchiveTools.backupName(now)),
    );
    expect(p.basename(zip.path), startsWith('share-archive-20261206-'));

    await Directory(lost.dirPath).delete(recursive: true);
    await File(p.join(inbox.path, 'projects', 'ideas.json')).delete();

    expect(await ArchiveTools.restoreBackup(zip.path, inbox), 1);
    final ids = (await vault().listItems()).map((e) => e.item.id);
    expect(ids, containsAll([kept.id, lost.id]));
    expect((await vault().listProjects()).single.name, 'Ideas');
    // A second restore adds nothing.
    expect(await ArchiveTools.restoreBackup(zip.path, inbox), 0);
  });

  test('rejects a zip that is not a backup', () async {
    final other = Directory(p.join(tmp.path, 'other'))..createSync();
    File(p.join(other.path, 'x.txt')).writeAsStringSync('x');
    final zip = await ArchiveTools.createBackup(
      other,
      p.join(tmp.path, 'other.zip'),
    );
    expect(
      () => ArchiveTools.restoreBackup(zip.path, inbox),
      throwsFormatException,
    );
  });

  test('moving the archive copies items into the new folder', () async {
    await vault().createItem(const CaptureInput(text: 'one'));
    await vault().createItem(const CaptureInput(text: 'two'));
    final target = Directory(p.join(tmp.path, 'Shared', 'Inbox'));
    expect(await ArchiveTools.isWritable(target), isTrue);
    expect(await ArchiveTools.mergeInto(inbox, target), 2);
    expect(await Vault(target).listItems(), hasLength(2));
    expect(await vault().listItems(), hasLength(2), reason: 'source kept');
  });

  test('writes .stignore', () async {
    final f = await ArchiveTools.writeStignore(inbox);
    expect(f.readAsStringSync(), contains('*.tmp'));
  });

  test('turns folder URIs into paths', () {
    expect(
      StorageAccess.uriToPath(
        Uri.parse(
          'content://com.android.externalstorage.documents/tree/'
          'primary%3ADocuments%2FShareArchive',
        ),
      ),
      '/storage/emulated/0/Documents/ShareArchive',
    );
    expect(
      StorageAccess.uriToPath(
        Uri.parse(
          'content://com.android.externalstorage.documents/tree/1A2B-3C4D%3A',
        ),
      ),
      '/storage/1A2B-3C4D',
    );
    expect(
      StorageAccess.uriToPath(
        Uri.parse('content://com.google.android.apps.docs/tree/x'),
      ),
      isNull,
    );
    expect(
      StorageAccess.uriToPath(Uri.file('/home/me/Inbox')),
      '/home/me/Inbox',
    );
  });
}
