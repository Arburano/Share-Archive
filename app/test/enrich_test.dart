import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:share_archive/core/rate_limiter.dart';
import 'package:share_archive/pipeline/enrich.dart';
import 'package:share_archive/pipeline/enrich_queue.dart';
import 'package:share_archive/providers/llm.dart';
import 'package:share_archive/vault/vault.dart';

class FakeLlm implements Llm {
  FakeLlm(this.answer);

  /// Returns the output for a prompt, or throws.
  Map<String, Object?> Function(String prompt) answer;
  final prompts = <String>[];

  @override
  String get model => 'fake';

  @override
  Future<Map<String, Object?>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
  }) async {
    prompts.add(prompt);
    return answer(prompt);
  }
}

Map<String, Object?> _good(String _) => {
  'title': '  Blind auction  ',
  'summary': 'Players bid without seeing the lot.',
  'keyPoints': ['Bids are hidden', 42],
  'tags': ['#Auction', 'auction', 'Game Show'],
  'contentType': 'idea',
  'language': 'EN',
};

const _article =
    'A long enough text about a blind auction game show where players bid '
    'on containers they cannot see.';

void main() {
  late Directory root;
  late Vault vault;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('enrich_test');
    vault = Vault(root, deviceKind: 'phone');
  });

  tearDown(() => root.delete(recursive: true));

  test('clean() normalises tags, language and drops bad values', () {
    final ai = EnrichStep.clean(_good(''));
    expect(ai['title'], 'Blind auction');
    expect(ai['tags'], ['auction', 'game show']);
    expect(ai['keyPoints'], ['Bids are hidden']);
    expect(ai['language'], 'en');
    expect(
      EnrichStep.clean({..._good(''), 'contentType': 'meme'}),
      isNot(contains('contentType')),
    );
    expect(() => EnrichStep.clean({'title': 'x'}), throwsA(isA<BadResponse>()));
  });

  test('enriches text items and leaves bare links for fetch', () async {
    final text = (await vault.createItem(
      const CaptureInput(text: _article, note: 'for the show'),
    )).item;
    final link = (await vault.createItem(
      const CaptureInput(text: 'https://example.com/post/1'),
    )).item;
    final llm = FakeLlm(_good);
    final done = <String>[];

    final outcome = await EnrichQueue(
      vault: vault,
      step: EnrichStep(llm),
      onItemDone: done.add,
    ).run();

    expect(outcome, isA<QueueDone>());
    expect(done, [text.id]);
    expect(llm.prompts.single, contains('User note: for the show'));

    final saved = (await vault.readItem(text.id))!;
    expect(saved.status['enrich'], 'done');
    expect(saved.aiTitle, 'Blind auction');
    expect(saved.tags, ['auction', 'game show']);
    final json =
        jsonDecode(File(p.join(saved.dirPath, 'item.json')).readAsStringSync())
            as Map<String, Object?>;
    expect((json['fields']! as Map)['ai'], isNotNull);
    expect((await vault.readItem(link.id))!.status['enrich'], 'pending');
  });

  test('local-only topics are skipped without calling the model', () async {
    await Directory(p.join(root.path, 'projects')).create();
    File(p.join(root.path, 'projects', 'secret.json')).writeAsStringSync(
      jsonEncode({
        'schemaVersion': 1,
        'id': 'secret',
        'name': 'Secret',
        'localOnly': true,
      }),
    );
    final item = (await vault.createItem(
      const CaptureInput(text: _article, projectId: 'secret'),
    )).item;
    final llm = FakeLlm(_good);
    await EnrichQueue(vault: vault, step: EnrichStep(llm)).run();
    expect(llm.prompts, isEmpty);
    expect((await vault.readItem(item.id))!.status['enrich'], 'skipped');
  });

  test('quota stops the run and marks the item waiting_quota', () async {
    final item = (await vault.createItem(
      const CaptureInput(text: _article),
    )).item;
    final retryAt = DateTime.utc(2026, 12, 7, 8);
    final outcome = await EnrichQueue(
      vault: vault,
      step: EnrichStep(
        FakeLlm((_) => throw QuotaExceeded('quota', retryAt: retryAt)),
      ),
    ).run();
    expect(outcome, isA<QueueWaitingQuota>());
    expect((outcome as QueueWaitingQuota).retryAt, retryAt);
    expect((await vault.readItem(item.id))!.status['enrich'], 'waiting_quota');
  });

  test('missing key leaves items untouched', () async {
    final item = (await vault.createItem(
      const CaptureInput(text: _article),
    )).item;
    final outcome = await EnrichQueue(
      vault: vault,
      step: EnrichStep(FakeLlm((_) => throw const MissingKey('no key'))),
    ).run();
    expect(outcome, isA<QueueNeedsKey>());
    expect((await vault.readItem(item.id))!.status['enrich'], 'pending');
  });

  test('a bad answer fails one item, records the error, goes on', () async {
    final a = (await vault.createItem(
      const CaptureInput(text: '$_article First.'),
    )).item;
    final b = (await vault.createItem(
      const CaptureInput(text: '$_article Second.'),
    )).item;
    final outcome = await EnrichQueue(
      vault: vault,
      step: EnrichStep(
        FakeLlm(
          (prompt) => prompt.contains('Second')
              ? throw const BadResponse('garbage')
              : _good(prompt),
        ),
      ),
    ).run();
    expect(outcome.processed, 2);
    final failed = (await vault.readItem(b.id))!;
    expect(failed.status['enrich'], 'failed');
    expect(failed.errors['enrich'], 'garbage');
    expect((await vault.readItem(a.id))!.status['enrich'], 'done');

    // Retry clears the error once it succeeds.
    await vault.setStep(b.id, 'enrich', 'pending');
    await EnrichQueue(vault: vault, step: EnrichStep(FakeLlm(_good))).run();
    final retried = (await vault.readItem(b.id))!;
    expect(retried.status['enrich'], 'done');
    expect(retried.errors, isEmpty);
  });

  group('automatic retry', () {
    late DateTime now;
    late Vault clocked;
    late MemoryCounterStore retries;

    setUp(() {
      now = DateTime.utc(2026, 12, 6, 10);
      clocked = Vault(root, deviceKind: 'phone', clock: () => now);
      retries = MemoryCounterStore();
    });

    EnrichQueue queue(Llm llm) => EnrichQueue(
      vault: clocked,
      step: EnrichStep(llm),
      retries: retries,
      clock: () => now,
    );

    test('a failed item is retried after the backoff delay', () async {
      final item = (await clocked.createItem(
        const CaptureInput(text: _article),
      )).item;
      final failing = FakeLlm((_) => throw const BadResponse('garbage'));
      final first = await queue(failing).run();
      expect(
        (first as QueueDone).nextRetryAt,
        now.add(const Duration(minutes: 2)),
      );

      now = now.add(const Duration(minutes: 1));
      final llm = FakeLlm(_good);
      final early = await queue(llm).run();
      expect(llm.prompts, isEmpty);
      expect(
        (early as QueueDone).nextRetryAt,
        DateTime.utc(2026, 12, 6, 10, 2),
      );

      now = now.add(const Duration(minutes: 1));
      await queue(llm).run();
      expect(llm.prompts, hasLength(1));
      expect((await clocked.readItem(item.id))!.status['enrich'], 'done');
      expect(retries.read(EnrichQueue.retryKey(item.id)), 0);
    });

    test('gives up after the last delay until a manual retry', () async {
      final item = (await clocked.createItem(
        const CaptureInput(text: _article),
      )).item;
      final failing = FakeLlm((_) => throw const BadResponse('garbage'));
      await queue(failing).run();
      for (final delay in EnrichQueue.retryDelays) {
        now = now.add(delay);
        await queue(failing).run();
      }
      expect(failing.prompts, hasLength(EnrichQueue.retryDelays.length + 1));

      now = now.add(const Duration(days: 30));
      final last = await queue(failing).run();
      expect(failing.prompts, hasLength(EnrichQueue.retryDelays.length + 1));
      expect((last as QueueDone).nextRetryAt, isNull);
      expect((await clocked.readItem(item.id))!.status['enrich'], 'failed');
    });
  });

  test('items skipped for privacy are processed once it is off', () async {
    final project = await vault.createProject('Secret', localOnly: true);
    final item = (await vault.createItem(
      CaptureInput(text: _article, projectId: project.id),
    )).item;
    final llm = FakeLlm(_good);
    await EnrichQueue(vault: vault, step: EnrichStep(llm)).run();
    expect((await vault.readItem(item.id))!.status['enrich'], 'skipped');

    await vault.setProjectLocalOnly(project.id, localOnly: false);
    await EnrichQueue(vault: vault, step: EnrichStep(llm)).run();
    expect(llm.prompts, hasLength(1));
    expect((await vault.readItem(item.id))!.status['enrich'], 'done');
  });
}
