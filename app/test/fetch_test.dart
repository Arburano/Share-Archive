import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:share_archive/downloaders/instagram.dart';
import 'package:share_archive/downloaders/page_fetcher.dart';
import 'package:share_archive/downloaders/video_downloader.dart';
import 'package:share_archive/features/item/item_media.dart';
import 'package:share_archive/pipeline/fetch.dart';
import 'package:share_archive/pipeline/step_queue.dart';
import 'package:share_archive/pipeline/transcribe.dart';
import 'package:share_archive/providers/groq/groq_transcriber.dart';
import 'package:share_archive/providers/llm.dart';
import 'package:share_archive/providers/transcriber.dart';
import 'package:share_archive/vault/vault.dart';
import 'package:share_archive/vault/vtt.dart';

import 'youtube_post_test.dart' show desktopHtml, postData;

/// yt-dlp stand-in: writes what yt-dlp would into the folder.
class FakeVideos implements VideoDownloader {
  FakeVideos({this.noVideo = false, this.metered = false});

  final bool noVideo;
  final bool metered;
  final fetched = <String>[];
  bool? lastWithVideo;
  String? lastCookies;

  @override
  bool get available => true;

  @override
  Future<String> version() async => '2026.11.01';

  @override
  Future<String> update() async => 'done';

  @override
  Future<bool> isMetered() async => metered;

  @override
  Future<VideoFetch> fetch(
    String url,
    Directory dir, {
    required bool withVideo,
    File? cookies,
    void Function(double percent)? onProgress,
  }) async {
    fetched.add(url);
    lastWithVideo = withVideo;
    lastCookies = cookies?.readAsStringSync();
    if (noVideo) {
      throw const DownloadFailed('There is no video', noVideo: true);
    }
    File(p.join(dir.path, 'media.info.json')).writeAsStringSync(
      jsonEncode({
        'title': 'Blind auction',
        'description': 'How a blind auction works.',
        'uploader': 'Show maker',
        'duration': 61,
        'upload_date': '20261201',
        'language': 'uk',
        'formats': ['huge'],
      }),
    );
    File(p.join(dir.path, 'thumb.jpg')).writeAsBytesSync([1, 2, 3]);
    File(p.join(dir.path, 'subs.uk.vtt')).writeAsStringSync(
      'WEBVTT\n\n00:00:00.000 --> 00:00:02.000\nПривіт усім\n\n'
      '00:00:02.000 --> 00:00:04.000\nПривіт усім\nсьогодні про аукціон наосліп\n',
    );
    if (withVideo) {
      File(p.join(dir.path, 'media.mp4')).writeAsBytesSync([0, 0, 0, 1]);
    }
    onProgress?.call(100);
    return YtDlp.collect(dir);
  }

  @override
  Future<File> audioForTranscript(
    String source,
    Directory dir, {
    void Function(double percent)? onProgress,
  }) async {
    final f = File(p.join(dir.path, 'audio.mp3'))..writeAsBytesSync([9]);
    return f;
  }
}

class FakePages extends PageFetcher {
  FakePages({this.post, this.sessionEnded = false, this.embed = _igEmbed});

  final fetched = <Uri>[];

  /// What Instagram's API answers with a session.
  final InstagramPost? post;
  final bool sessionEnded;
  final String embed;
  final apiCalls = <(String, String)>[];

  @override
  Future<InstagramPost> instagramPost(String shortcode, String cookies) async {
    apiCalls.add((shortcode, cookies));
    if (sessionEnded) throw const InstagramSignInNeeded();
    return post ?? (throw const BadResponse('no post'));
  }

  @override
  Future<FetchedPage> fetch(Uri url) async {
    fetched.add(url);
    if (url.host.contains('instagram')) {
      return PageFetcher.extract(_loginWall, url);
    }
    if (url.host == 'empty.example') return PageFetcher.extract('<html/>', url);
    return PageFetcher.extract(_articleHtml, url);
  }

  @override
  Future<(String, Uri)> fetchHtml(Uri url) async {
    fetched.add(url);
    return (embed, url);
  }

  /// CDN pictures of the fake post: a different file per URL.
  @override
  Future<String?> downloadImage(String url, File target) async {
    if (!url.contains('cdninstagram')) return null;
    await target.writeAsString('jpeg of $url');
    return 'image/jpeg';
  }
}

class FakeTranscriber implements Transcriber {
  int calls = 0;

  @override
  int get maxBytes => 25 * 1024 * 1024;

  @override
  Set<String> get extensions => const {'.mp3', '.mp4'};

  @override
  Future<Transcript> transcribe(File audio, {String? language}) async {
    calls++;
    return const Transcript([
      Cue(
        Duration.zero,
        Duration(seconds: 3),
        'Hello there, today we talk about auctions',
      ),
    ], language: 'en');
  }
}

const _loginWall =
    '<html><head><title>Instagram</title></head><body><div id="root">'
    '</div></body></html>';

const _igEmbed = '''
<html><body><div class="Embed">
<div class="Header"><span class="UsernameText">stage.design</span></div>
<div class="EmbeddedMedia"><img class="EmbeddedMediaImage" alt="Photo"
 src="https://scontent.cdninstagram.com/v/t51/a.jpg"></div>
<div class="Caption"><a class="CaptionUsername" href="#">stage.design</a>
<br/>Light tunnel for the final round<br/>#stage #lighting
<div class="CaptionComments">View all 12 comments</div></div>
</div></body></html>
''';

final _paragraph =
    'The blind auction is a game show format where players bid on '
    'containers whose contents they cannot see before the hammer falls. ';

final _articleHtml =
    '''
<html><head>
<title>Ignored</title>
<meta property="og:title" content="Blind auctions explained">
<meta property="og:site_name" content="Show Weekly">
<meta name="author" content="Ann Writer">
<meta property="article:published_time" content="2026-11-30T10:00:00Z">
</head><body>
<nav class="menu"><a href="/">Home</a> <a href="/a">About</a></nav>
<article>
<h1>Blind auctions explained</h1>
<p>${_paragraph * 3}</p>
<h2>Rules</h2>
<p>${_paragraph * 2}</p>
<ul><li>Bids are hidden</li><li>Highest bid wins</li></ul>
</article>
<footer class="footer">Copyright and cookies</footer>
</body></html>
''';

void main() {
  late Directory root;
  late Directory staging;
  late Vault vault;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('fetch_test');
    staging = Directory(p.join(root.path, 'staging'))..createSync();
    vault = Vault(Directory(p.join(root.path, 'Inbox')), deviceKind: 'phone');
  });

  tearDown(() => root.delete(recursive: true));

  group('vtt', () {
    test('parses cues, strips tags and collapses rolling captions', () {
      final cues = parseVtt(
        'WEBVTT\n\n'
        '00:00:01.000 --> 00:00:02.500 align:start\n'
        '<c>Hello</c> <00:00:01.500>world\n\n'
        '00:00:02.500 --> 00:00:04.000\n'
        'Hello world\n'
        'again &amp; again\n',
      );
      expect(cues, hasLength(2));
      expect(cues[0].text, 'Hello world');
      expect(cues[0].end, const Duration(milliseconds: 2500));
      expect(cues[1].text, 'again & again');
    });

    test('round-trips through toVtt and breaks paragraphs on pauses', () {
      final vtt = toVtt(const [
        Cue(Duration.zero, Duration(seconds: 1), 'One.'),
        Cue(Duration(seconds: 1), Duration(seconds: 2), 'Two.'),
        Cue(Duration(seconds: 10), Duration(seconds: 11), 'Three.'),
      ]);
      expect(vtt, startsWith('WEBVTT'));
      expect(parseVtt(vtt), hasLength(3));
      expect(vttToText(vtt), 'One. Two.\n\nThree.');
    });

    test('reads SRT timings', () {
      final cues = parseVtt('1\n00:01:02,500 --> 00:01:03,000\nHi\n');
      expect(cues.single.start, const Duration(seconds: 62, milliseconds: 500));
    });
  });

  group('page extract', () {
    test('finds the article, metadata and drops navigation', () {
      final page = PageFetcher.extract(
        _articleHtml,
        Uri.parse('https://example.com/a'),
      );
      expect(page.title, 'Blind auctions explained');
      expect(page.siteName, 'Show Weekly');
      expect(page.author, 'Ann Writer');
      expect(page.publishedAt, DateTime.utc(2026, 11, 30, 10));
      expect(page.text, contains('## Rules'));
      expect(page.text, contains('- Highest bid wins'));
      expect(page.text, isNot(contains('Home')));
      expect(page.text, isNot(contains('cookies')));
      final md = page.toMarkdown();
      expect(md, startsWith('# Blind auctions explained'));
      // The article's own h1 repeats the title and is dropped.
      expect('# Blind auctions explained'.allMatches(md), hasLength(1));
    });
  });

  group('yt-dlp helpers', () {
    test('fetch args cap quality and skip the video when asked', () {
      final dir = Directory('/x');
      final withVideo = YtDlp.fetchArgs(dir, withVideo: true);
      expect(withVideo, contains('--write-info-json'));
      expect(withVideo, contains('--no-playlist'));
      expect(withVideo, contains('--ignore-errors'));
      expect(withVideo.join(' '), contains('res:720'));
      expect(withVideo, isNot(contains('--skip-download')));
      final noVideo = YtDlp.fetchArgs(dir, withVideo: false);
      expect(noVideo, contains('--skip-download'));
      expect(noVideo, contains('--write-subs'));
    });

    test('collect trims info and finds files', () async {
      final dir = Directory(p.join(root.path, 'c'))..createSync();
      await FakeVideos().fetch('u', dir, withVideo: true);
      final v = YtDlp.collect(dir);
      expect(v.info.containsKey('formats'), isFalse);
      expect(v.title, 'Blind auction');
      expect(v.author, 'Show maker');
      expect(v.durationSec, 61);
      expect(v.publishedAt, DateTime.utc(2026, 12));
      expect(p.basename(v.video!.path), 'media.mp4');
      expect(p.basename(v.thumbnail!.path), 'thumb.jpg');
      expect(v.subtitles, hasLength(1));
    });

    test('bestSubtitles prefers the language, then -orig', () {
      final subs = [
        File('subs.en.vtt'),
        File('subs.uk.vtt'),
        File('subs.uk-orig.vtt'),
      ];
      expect(
        p.basename(YtDlp.bestSubtitles(subs, 'uk')!.path),
        'subs.uk-orig.vtt',
      );
      expect(
        p.basename(YtDlp.bestSubtitles(subs, 'de')!.path),
        'subs.uk-orig.vtt',
      );
      expect(YtDlp.bestSubtitles(const [], 'uk'), isNull);
    });

    test('classify maps errors to types', () {
      final noVideo = YtDlp.classify(
        'ERROR: [twitter] 1: No video could be found in this tweet',
      );
      expect(noVideo, isA<DownloadFailed>());
      expect((noVideo as DownloadFailed).noVideo, isTrue);
      expect(
        YtDlp.classify(
          'ERROR: Unable to download webpage: <urlopen error [Errno 7]>',
        ),
        isA<NetworkError>(),
      );
      expect(
        YtDlp.classify('ERROR: HTTP Error 429: Too Many Requests'),
        isA<QuotaExceeded>(),
      );
      final other = YtDlp.classify('ERROR: Private video');
      expect(other, isA<DownloadFailed>());
      expect(other.message, 'Private video');
    });
  });

  test('Groq verbose_json becomes cues with an ISO language', () {
    final t = GroqTranscriber.parse({
      'language': 'Ukrainian',
      'segments': [
        {'start': 0.0, 'end': 1.5, 'text': ' Привіт '},
        {'start': 1.5, 'end': 2.0, 'text': '  '},
      ],
    });
    expect(t.language, 'uk');
    expect(t.cues.single.text, 'Привіт');
    expect(t.cues.single.end, const Duration(milliseconds: 1500));
  });

  group('fetch and transcribe steps', () {
    StepQueue fetchQueue(
      FakeVideos videos,
      FakePages pages, {
      VideoMode mode = VideoMode.always,
      String? cookies,
    }) => StepQueue(
      vault: vault,
      runner: FetchRunner(
        vault: vault,
        pages: pages,
        videos: videos,
        staging: staging,
        videoMode: mode,
        instagramCookies: cookies,
      ),
    );

    StepQueue transcribeQueue(FakeTranscriber t, {bool key = true}) =>
        StepQueue(
          vault: vault,
          runner: TranscribeRunner(
            vault: vault,
            transcriber: t,
            videos: FakeVideos(),
            staging: staging,
            hasKey: () async => key,
          ),
        );

    test('a video link is downloaded with metadata, then subtitles become '
        'the transcript', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://www.tiktok.com/@a/video/1'),
      );
      final id = r.item.id;
      final videos = FakeVideos();
      final pages = FakePages();
      await fetchQueue(videos, pages).run();

      var entry = (await vault.readEntry(id))!;
      final item = entry.item;
      expect(item.status['fetch'], 'done');
      expect(item.sourceTitle, 'Blind auction');
      expect(item.durationSec, 61);
      expect(item.kind, 'video');
      expect(
        {for (final m in item.media) m.role},
        {'video', 'thumbnail', 'subtitles'},
      );
      expect(entry.fetched, contains('How a blind auction works.'));
      expect(pages.fetched, isEmpty);
      expect(
        File(p.join(item.dirPath, 'source.info.json')).existsSync(),
        isTrue,
      );
      expect(staging.listSync(), isEmpty);

      final t = FakeTranscriber();
      await transcribeQueue(t).run();
      entry = (await vault.readEntry(id))!;
      expect(entry.item.status['transcribe'], 'done');
      expect(entry.transcript, 'Привіт усім сьогодні про аукціон наосліп');
      expect(t.calls, 0, reason: 'subtitles need no speech-to-text');
    });

    test('a post without video falls back to reading the page', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://x.com/a/status/1'),
      );
      final pages = FakePages();
      await fetchQueue(FakeVideos(noVideo: true), pages).run();
      final entry = (await vault.readEntry(r.item.id))!;
      expect(entry.item.status['fetch'], 'done');
      expect(pages.fetched, hasLength(1));
      expect(entry.fetched, contains('## Rules'));
      expect(entry.item.author, 'Ann Writer');
    });

    test(
      'a YouTube community post is read from its page, not yt-dlp',
      () async {
        final r = await vault.createItem(
          const CaptureInput(text: 'https://www.youtube.com/post/Ugkx1'),
        );
        expect(r.item.kind, 'post');
        final videos = FakeVideos();
        final pages = FakePages(embed: desktopHtml(postData()));
        await fetchQueue(videos, pages).run();
        final entry = (await vault.readEntry(r.item.id))!;
        expect(entry.item.status['fetch'], 'done');
        expect(videos.fetched, isEmpty);
        expect(entry.item.kind, 'post');
        expect(entry.fetched, contains('https://example.org/articles/42/'));
        expect(entry.item.author, 'Channel "One"');
        await transcribeQueue(FakeTranscriber()).run();
        expect(
          (await vault.readEntry(r.item.id))!.item.status['transcribe'],
          isNot('failed'),
        );
      },
    );

    test('an Instagram photo post is read from its embed view', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://www.instagram.com/p/Df7VyEPiCtL/'),
      );
      final pages = FakePages();
      await fetchQueue(FakeVideos(noVideo: true), pages).run();
      final entry = (await vault.readEntry(r.item.id))!;
      expect(entry.item.status['fetch'], 'done');
      expect(
        pages.fetched.last.toString(),
        'https://www.instagram.com/p/Df7VyEPiCtL/embed/captioned/',
      );
      expect(entry.item.author, 'stage.design');
      expect(entry.fetched, contains('Light tunnel for the final round'));
      expect(entry.fetched, isNot(contains('View all')));
      expect(entry.item.kind, 'post');
    });

    const session = 'sessionid=42%3Aabc; csrftoken=tok; ds_user_id=42';
    const carousel = InstagramPost(
      code: 'Df7VyEPiCtL',
      username: 'stage.design',
      caption: 'Light tunnel for the final round',
      images: [
        'https://scontent.cdninstagram.com/v/1.jpg',
        'https://scontent.cdninstagram.com/v/2.jpg',
      ],
    );

    test('signed in: every picture of a photo post, without yt-dlp', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://www.instagram.com/p/Df7VyEPiCtL/'),
      );
      final videos = FakeVideos();
      final pages = FakePages(post: carousel);
      await fetchQueue(videos, pages, cookies: session).run();
      final entry = (await vault.readEntry(r.item.id))!;
      expect(entry.item.status['fetch'], 'done');
      expect(pages.apiCalls.single, ('Df7VyEPiCtL', session));
      expect(videos.fetched, isEmpty);
      final images = entry.item.media.where((m) => m.role == 'image');
      expect(images.map((m) => m.file), [
        'media/image1.jpg',
        'media/image2.jpg',
      ]);
      expect(entry.item.kind, 'post');
      expect(entry.item.author, 'stage.design');
      expect(entry.fetched, contains('Light tunnel for the final round'));
      // The session stays out of the item and the staging folder.
      expect(staging.listSync(), isEmpty);
      for (final f in Directory(entry.item.dirPath).listSync(recursive: true)) {
        if (f is File && !f.path.endsWith('.jpg')) {
          expect(f.readAsStringSync(), isNot(contains('sessionid')));
        }
      }

      // Downloading again does not duplicate the pictures.
      await vault.setStep(r.item.id, 'fetch', 'pending');
      await fetchQueue(videos, pages, cookies: session).run();
      final again = (await vault.readEntry(r.item.id))!.item;
      expect(again.media.where((m) => m.role == 'image'), hasLength(2));
    });

    test('signed in: a video post goes to yt-dlp with the session', () async {
      await vault.createItem(
        const CaptureInput(text: 'https://www.instagram.com/reel/Df7VyEPiCtL/'),
      );
      final videos = FakeVideos();
      final pages = FakePages(
        post: const InstagramPost(code: 'Df7VyEPiCtL', hasVideo: true),
      );
      await fetchQueue(videos, pages, cookies: session).run();
      expect(videos.fetched, hasLength(1));
      expect(videos.lastCookies, contains('\tsessionid\t42%3Aabc'));
      expect(staging.listSync(), isEmpty);
    });

    test('without a session a hidden post asks to sign in', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://www.instagram.com/p/Df7VyEPiCtL/'),
      );
      final videos = FakeVideos(noVideo: true);
      await fetchQueue(videos, FakePages(embed: _loginWall)).run();
      var item = (await vault.readEntry(r.item.id))!.item;
      expect(item.status['fetch'], 'failed');
      expect(item.errors['fetch'], startsWith(FetchRunner.instagramSignIn));
      expect(videos.lastCookies, isNull);

      // An ended session says so.
      await vault.setStep(r.item.id, 'fetch', 'pending');
      await fetchQueue(
        videos,
        FakePages(embed: _loginWall, sessionEnded: true),
        cookies: session,
      ).run();
      item = (await vault.readEntry(r.item.id))!.item;
      expect(item.errors['fetch'], FetchRunner.instagramSessionEnded);
    });

    test(
      'a link with nothing readable fails instead of looking done',
      () async {
        final r = await vault.createItem(
          const CaptureInput(text: 'https://empty.example/a'),
        );
        await fetchQueue(FakeVideos(), FakePages()).run();
        final item = (await vault.readEntry(r.item.id))!.item;
        expect(item.status['fetch'], 'failed');
        expect(item.errors['fetch'], 'Nothing readable at this link');
      },
    );

    test('an article link is read as a page and becomes an article', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://example.com/post'),
      );
      final videos = FakeVideos();
      await fetchQueue(videos, FakePages()).run();
      final entry = (await vault.readEntry(r.item.id))!;
      expect(videos.fetched, isEmpty);
      expect(entry.item.kind, 'article');
      expect(entry.title, 'Blind auctions explained');
      expect(entry.preview, isNotEmpty);
    });

    test('videos wait for Wi-Fi on metered networks', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://youtu.be/abc'),
      );
      final videos = FakeVideos(metered: true);
      final out = await fetchQueue(
        videos,
        FakePages(),
        mode: VideoMode.wifi,
      ).run();
      expect(out, isA<QueueDone>());
      expect((out as QueueDone).nextRetryAt, isNotNull);
      expect(videos.fetched, isEmpty);
      final entry = (await vault.readEntry(r.item.id))!;
      expect(entry.item.status['fetch'], 'pending');
    });

    test("Don't download: preview only, even on mobile data", () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://youtu.be/abc', skipVideo: true),
      );
      expect(r.item.skipVideo, isTrue);
      final videos = FakeVideos(metered: true);
      await fetchQueue(videos, FakePages(), mode: VideoMode.wifi).run();
      expect(videos.lastWithVideo, isFalse);
      final item = (await vault.readEntry(r.item.id))!.item;
      expect(item.status['fetch'], 'done');
      expect(item.media.where((m) => m.isVideo), isEmpty);
      expect(item.media.any((m) => m.role == 'thumbnail'), isTrue);
      expect(missingVideo(item), isTrue);
    });

    test('a page with only its title counts as nothing downloaded', () {
      expect(hasFetchedText('# Instagram'), isFalse);
      expect(hasFetchedText('# Instagram\n\nInstagram'), isFalse);
      expect(hasFetchedText(''), isFalse);
      expect(hasFetchedText('# Post\n\nA blind auction explained.'), isTrue);
      expect(hasFetchedText('# Пост\n\nСліпий аукціон пояснено.'), isTrue);
    });

    test('video mode off still saves the description', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://youtu.be/abc'),
      );
      final videos = FakeVideos();
      await fetchQueue(videos, FakePages(), mode: VideoMode.off).run();
      expect(videos.lastWithVideo, isFalse);
      final item = (await vault.readEntry(r.item.id))!.item;
      expect(item.media.where((m) => m.isVideo), isEmpty);
      expect(item.sourceTitle, 'Blind auction');
      expect(missingVideo(item), isTrue);

      // "Download video": forced items get the video even in mode Never,
      // and files saved before are not duplicated.
      await vault.setStep(r.item.id, 'fetch', 'pending');
      await StepQueue(
        vault: vault,
        runner: FetchRunner(
          vault: vault,
          pages: FakePages(),
          videos: videos,
          staging: staging,
          videoMode: VideoMode.off,
          forced: {r.item.id},
        ),
      ).run();
      expect(videos.lastWithVideo, isTrue);
      final again = (await vault.readEntry(r.item.id))!.item;
      expect(again.media.map((m) => m.role).toList()..sort(), [
        'subtitles',
        'thumbnail',
        'video',
      ]);
      expect(missingVideo(again), isFalse);
    });

    test('without subtitles speech goes to the transcriber; without a key '
        'the step is skipped with a hint', () async {
      final r = await vault.createItem(
        const CaptureInput(text: 'https://youtu.be/abc'),
      );
      final id = r.item.id;
      await vault.saveFetched(
        id,
        content: '# A video',
        source: const {'durationSec': 30},
        kind: 'video',
      );

      final t = FakeTranscriber();
      await transcribeQueue(t, key: false).run();
      var item = (await vault.readEntry(id))!.item;
      expect(item.status['transcribe'], 'skipped');
      expect(item.errors['transcribe'], TranscribeRunner.noKey);

      await transcribeQueue(t).run();
      final entry = (await vault.readEntry(id))!;
      item = entry.item;
      expect(item.status['transcribe'], 'done');
      expect(t.calls, 1);
      expect(entry.transcript, 'Hello there, today we talk about auctions');
      expect(item.json['source'], containsPair('language', 'en'));
    });

    test('items without a link skip fetch and transcribe', () async {
      final r = await vault.createItem(const CaptureInput(text: 'just a note'));
      expect(r.item.status['fetch'], 'skipped');
      expect(r.item.status['transcribe'], 'skipped');
    });
  });
}
