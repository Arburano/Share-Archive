import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:share_archive/features/topics/moodboard.dart';
import 'package:share_archive/pipeline/enrich.dart';
import 'package:share_archive/pipeline/enrich_queue.dart';
import 'package:share_archive/providers/groq/groq_transcriber.dart';
import 'package:share_archive/vault/board.dart';
import 'package:share_archive/vault/item.dart';
import 'package:share_archive/vault/vault.dart';
import 'package:share_archive/vault/vtt.dart';

void main() {
  late Directory root;
  late Vault vault;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('round5_test');
    vault = Vault(root, deviceKind: 'phone');
  });

  tearDown(() => root.delete(recursive: true));

  group('no speech', () {
    test('music markers and hallucinations are not speech', () {
      expect(hasSpeech('Ah\n\nyou'), isFalse);
      expect(hasSpeech('[Music] ♪ la la ♪ Thank you.'), isFalse);
      expect(hasSpeech('Продолжение следует...'), isFalse);
      expect(hasSpeech('як зрозуміти чи підходить він для шлюбу'), isTrue);
    });

    test('Groq drops segments Whisper heard as noise', () {
      final t = GroqTranscriber.parse({
        'text': 'Ah you',
        'segments': [
          {
            'start': 0,
            'end': 2,
            'text': 'Ah',
            'no_speech_prob': 0.8,
            'avg_logprob': -0.9,
          },
          {
            'start': 2,
            'end': 4,
            'text': 'you',
            'no_speech_prob': 0.95,
            'avg_logprob': -0.2,
          },
        ],
      });
      expect(t.cues, isEmpty);
    });

    test('a silent video with only hashtags is not summarized; one with a '
        'real description is', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://www.tiktok.com/@a/video/1'),
      );
      final id = r.item.id;
      await vault.saveFetched(
        id,
        content: '# Clip\n\n#music #fyp #viral https://t.co/x',
        kind: 'video',
      );
      await vault.setStep(id, 'transcribe', 'done');
      // An old music transcript is ignored.
      await vault.saveTranscript(
        id,
        toVtt(const [Cue(Duration.zero, Duration(seconds: 1), 'you')]),
      );
      var entry = (await vault.readEntry(id))!;
      expect(entry.transcript, isEmpty);
      expect(EnrichStep.readiness(entry), EnrichReadiness.noSpeech);

      await vault.saveFetched(
        id,
        content:
            '# Clip\n\nI built this browser game with a new model and it '
            'handled the three.js scene, the game mechanics and the polish '
            'with barely any hand-holding. The whole process went smoother '
            'than I ever expected, and here is what I learned about it.',
      );
      entry = (await vault.readEntry(id))!;
      expect(EnrichStep.readiness(entry), EnrichReadiness.ready);
      expect(EnrichRunner.noSpeech, isNotEmpty);
    });
  });

  test('clean keeps a valid outline and drops broken sections', () {
    final ai = EnrichStep.clean({
      'title': 'T',
      'summary': 'S',
      'tags': ['a'],
      'outline': [
        {
          'heading': 'Shared views',
          'points': ['Money', 'Emigration', 3],
        },
        {
          'points': ['no heading'],
        },
        'junk',
      ],
    });
    expect(ai['outline'], [
      {
        'heading': 'Shared views',
        'points': ['Money', 'Emigration'],
      },
    ]);
  });

  test('long content asks the model for an outline', () {
    final entry = ItemEntryForTest.of(transcript: 'word ' * 400);
    expect(EnrichStep.prompt(entry), contains('also give an outline'));
    expect(
      EnrichStep.prompt(ItemEntryForTest.of(transcript: 'short')),
      contains('leave outline empty'),
    );
  });

  group('moodboard', () {
    test('places new tiles below groups and finds their group', () {
      const g = BoardGroup(id: 'g', name: 'Stage', x: 0, y: 0);
      final b = const Board(topicId: 't', groups: [g]).withPlaced(['a', 'b']);
      expect(b.tiles['a']!.y, greaterThan(g.y + g.h));
      expect(b.groupAt(b.tiles['a']!), isNull);
      final moved = b.copyWith(
        tiles: {...b.tiles, 'a': const TilePos(100, 100)},
      );
      expect(moved.groupAt(moved.tiles['a']!)?.name, 'Stage');
      // Placing again keeps existing positions.
      expect(moved.withPlaced(['a', 'b']).tiles['a']!.x, 100);
    });

    test('the vault stores the layout in boards/<topic>.json', () async {
      expect((await vault.readBoard('show')).groups, isEmpty);
      final b = const Board(
        topicId: 'show',
        groups: [BoardGroup(id: 'g', name: 'Light', x: 10, y: 20)],
        tiles: {'item/media/a.jpg': TilePos(30, 40)},
      );
      await vault.writeBoard(b);
      expect(
        File(p.join(root.path, 'boards', 'show.json')).existsSync(),
        isTrue,
      );
      final read = await vault.readBoard('show');
      expect(read.groups.single.name, 'Light');
      expect(read.tiles['item/media/a.jpg']!.x, 30);
    });

    test('tiles are photos and videos, not previews of pages', () async {
      final src = File(p.join(root.path, 'a.jpg'))..writeAsBytesSync([1]);
      final photo = await vault.createItem(
        CaptureInput(
          files: [
            CaptureFile(path: src.path, name: 'a.jpg', mime: 'image/jpeg'),
          ],
        ),
      );
      final video = await vault.createItem(
        const CaptureInput(text: 'https://youtu.be/x'),
      );
      final thumb = File(p.join(root.path, 't.jpg'))..writeAsBytesSync([2]);
      final mp4 = File(p.join(root.path, 'v.mp4'))..writeAsBytesSync([3]);
      await vault.saveFetched(
        video.item.id,
        files: [
          FetchedFile(path: thumb.path, name: 'thumb.jpg', role: 'thumbnail'),
          FetchedFile(path: mp4.path, name: 'video.mp4', role: 'video'),
        ],
        kind: 'video',
      );
      final page = await vault.createItem(
        const CaptureInput(text: 'https://example.com/a'),
      );
      final pthumb = File(p.join(root.path, 'p.jpg'))..writeAsBytesSync([4]);
      await vault.saveFetched(
        page.item.id,
        files: [
          FetchedFile(path: pthumb.path, name: 'thumb.jpg', role: 'thumbnail'),
        ],
      );
      final tiles = moodTiles(await vault.listItems());
      expect(tiles, hasLength(2));
      final v = tiles.firstWhere((t) => t.isVideo);
      expect(v.itemId, video.item.id);
      expect(v.imagePath, endsWith('thumb.jpg'));
      expect(v.videoPath, endsWith('video.mp4'));
      expect(tiles.where((t) => !t.isVideo).single.itemId, photo.item.id);
    });
  });
}

abstract final class ItemEntryForTest {
  static ItemEntry of({String transcript = ''}) => ItemEntry(
    Item(const {
      'id': 'x',
      'kind': 'video',
      'createdAt': '2026-12-07T00:00:00Z',
      'status': <String, Object?>{},
    }, dirPath: '/x'),
    '',
    transcript: transcript,
  );
}
