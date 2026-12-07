import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:share_archive/vault/vault.dart';

void main() {
  late Directory root;
  late Vault vault;
  late DateTime now;

  setUp(() async {
    now = DateTime.utc(2026, 12, 6, 10);
    root = await Directory.systemTemp.createTemp('vault_test');
    vault = Vault(root, deviceKind: 'phone', clock: () => now);
  });

  tearDown(() => root.delete(recursive: true));

  test('saves a link with pending steps under items/YYYY/MM/<id>', () async {
    final r = await vault.createItem(
      const CaptureInput(text: 'https://youtu.be/abc?utm_source=x'),
    );
    expect(r, isA<Created>());
    final item = r.item;
    expect(item.dirPath, contains(p.join('items', '2026', '12', item.id)));
    expect(item.kind, 'video');
    expect(item.platform, 'youtube');
    expect(item.canonicalUrl, 'https://youtu.be/abc');
    expect(item.status.values, everyElement('pending'));

    final json =
        jsonDecode(File(p.join(item.dirPath, 'item.json')).readAsStringSync())
            as Map<String, Object?>;
    expect(json['schemaVersion'], itemSchemaVersion);
    expect(json['createdOn'], 'phone');
    expect(
      File(p.join(item.dirPath, 'raw.txt')).readAsStringSync(),
      'https://youtu.be/abc?utm_source=x',
    );
    expect(
      Directory(item.dirPath).listSync().map((e) => e.path),
      isNot(contains(endsWith('.tmp'))),
    );
  });

  test('returns Duplicate for the same canonical URL', () async {
    await vault.createItem(const CaptureInput(text: 'https://example.com/a'));
    final again = await vault.createItem(
      const CaptureInput(text: 'https://example.com/a?utm_medium=share#top'),
    );
    expect(again, isA<Duplicate>());
    expect(await vault.listItems(), hasLength(1));
  });

  test('copies files into media/ with sha256, size and mime', () async {
    final src = File(p.join(root.path, 'notes.md'))
      ..writeAsStringSync('# Plan\n\nRound one: blind auction.');
    final pdf = File(p.join(root.path, 'doc.pdf'))
      ..writeAsBytesSync([37, 80, 68, 70]);
    final r = await vault.createItem(
      CaptureInput(
        files: [
          CaptureFile(path: src.path, name: 'notes.md'),
          CaptureFile(path: pdf.path, name: 'doc.pdf'),
        ],
      ),
    );
    final media = r.item.media;
    expect(r.item.kind, 'file');
    expect(media.map((m) => m.file), ['media/notes.md', 'media/doc.pdf']);
    expect(media.first.mime, 'text/markdown');
    expect(media.last.mime, 'application/pdf');
    expect(media.last.bytes, 4);
    expect(media.first.sha256, hasLength(64));

    final entries = await vault.listItems();
    expect(entries.single.text, contains('blind auction'));
    expect(entries.single.title, 'notes.md');
  });

  test('lists newest first and hides deleted items', () async {
    final a = await vault.createItem(const CaptureInput(text: 'first'));
    now = now.add(const Duration(hours: 1));
    final b = await vault.createItem(const CaptureInput(text: 'second'));
    expect((await vault.listItems()).map((e) => e.item.id), [
      b.item.id,
      a.item.id,
    ]);

    await vault.deleteItem(a.item.id);
    expect((await vault.listItems()).map((e) => e.item.id), [b.item.id]);
    expect(Directory(p.join(root.path, 'trash', a.item.id)).existsSync(), true);
  });

  test('pin and topics update the field and its timestamp', () async {
    final r = await vault.createItem(
      const CaptureInput(text: 'idea', note: 'for the show'),
    );
    now = now.add(const Duration(minutes: 5));
    await vault.setPinned(r.item.id, pinned: true);
    final item = await vault.setProjects(r.item.id, ['container-show']);
    expect(item.pinned, isTrue);
    expect(item.projectIds, ['container-show']);
    expect(item.userNote, 'for the show');
    final fields = item.json['fields']! as Map;
    expect(fields['pinned'], '2026-12-06T10:05:00.000Z');
    expect(fields['projects'], '2026-12-06T10:05:00.000Z');
  });

  test('keeps unknown fields on update', () async {
    final r = await vault.createItem(const CaptureInput(text: 'x'));
    final file = File(p.join(r.item.dirPath, 'item.json'));
    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    json['ai'] = {'title': 'From the future'};
    file.writeAsStringSync(jsonEncode(json));

    final updated = await vault.setPinned(r.item.id, pinned: true);
    expect(updated.aiTitle, 'From the future');
  });

  test('creates topics with unique transliterated slugs', () async {
    final a = await vault.createProject('Шоу «Контейнери»', description: 'd');
    final b = await vault.createProject('Шоу Контейнери');
    expect(a.id, 'shou-konteinery');
    expect(b.id, 'shou-konteinery-2');
    expect((await vault.listProjects()).map((p) => p.name), [
      'Шоу «Контейнери»',
      'Шоу Контейнери',
    ]);
  });

  test('rejects empty input', () {
    expect(
      () => vault.createItem(const CaptureInput(text: '  ')),
      throwsArgumentError,
    );
  });
}
