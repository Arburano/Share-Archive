import 'dart:io';

import 'package:path/path.dart' as p;

import '../downloaders/detect.dart';
import '../downloaders/instagram.dart';
import '../downloaders/page_fetcher.dart';
import '../downloaders/video_downloader.dart';
import '../downloaders/youtube_post.dart';
import '../providers/llm.dart';
import '../vault/item.dart';
import '../vault/vault.dart';
import 'enrich.dart';
import 'step_queue.dart';

/// `fetch` step: downloads what a saved link points to (docs/ingestion.md).
///
/// - videos, reels and posts with media → yt-dlp: metadata, description,
///   thumbnail, subtitles and (per [videoMode]) the video, ≤720p;
/// - other pages (and posts without a video) → [PageFetcher]: title,
///   author, date, main text and the preview image.
///
/// Whether the downloaded `content.md` says anything beyond its title:
/// a login wall read as a page leaves only `# Instagram`.
bool hasFetchedText(String markdown) {
  final title = markdown.split('\n').first.replaceFirst('# ', '').trim();
  final words = EnrichStep.fetchedBody(markdown)
      .split('\n')
      .where((l) => l.trim() != title)
      .join(' ')
      .split(RegExp(r'\s+'))
      // Any letter or digit: Dart's \w is ASCII-only even in unicode mode.
      .where((w) => RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(w));
  return words.length >= 3;
}

/// Files are staged in [staging] (app cache) and moved into the item by
/// the vault, the only writer of `Inbox/`.
class FetchRunner extends StepRunner {
  FetchRunner({
    required this.vault,
    required this.pages,
    required this.videos,
    required this.staging,
    this.videoMode = VideoMode.wifi,
    this.forced = const {},
    this.instagramCookies,
    this.onProgress,
  });

  /// Shown when Instagram hides a post from logged-out visitors.
  static const instagramSignIn =
      'Instagram did not show this post without login';

  /// Shown when the saved Instagram session stopped working.
  static const instagramSessionEnded = 'Instagram session ended';

  /// A link item whose download left nothing: no text beyond a title and
  /// no file (a login wall read as a page).
  static bool gotNothing(ItemEntry entry) =>
      entry.item.url != null &&
      !hasFetchedText(entry.fetched) &&
      !entry.item.media.any((m) => m.fetched);

  /// At most this many pictures of one carousel are saved.
  static const maxPostImages = 20;

  final Vault vault;
  final PageFetcher pages;
  final VideoDownloader videos;
  final Directory staging;
  final VideoMode videoMode;

  /// Items the user asked to download now, even on mobile data.
  final Set<String> forced;

  /// The user's own Instagram session (`Cookie` header), if signed in.
  final String? instagramCookies;

  String? get _igSession {
    final c = instagramCookies;
    return c != null && Instagram.hasSession(c) ? c : null;
  }

  final void Function(String itemId, double percent)? onProgress;

  bool _metered = false;

  /// Whether the last [prepare] found a metered network (videos wait).
  bool get metered => _metered;

  @override
  String get step => 'fetch';

  /// Downloading public pages sends nothing private to AI services.
  @override
  bool get skipsPrivate => false;

  @override
  bool get marksRunning => true;

  @override
  Future<void> prepare() async {
    if (!videos.available || videoMode != VideoMode.wifi) return;
    try {
      _metered = await videos.isMetered();
    } on Object {
      _metered = false;
    }
  }

  static Uri? _url(Item item) {
    final u = item.url;
    return u == null ? null : Uri.tryParse(u);
  }

  /// Whether [item] waits for Wi-Fi to download its video.
  bool waitsForWifi(Item item) {
    final url = _url(item);
    return url != null &&
        _metered &&
        !item.skipVideo &&
        !forced.contains(item.id) &&
        videos.available &&
        prefersYtDlp(url);
  }

  @override
  StepPlan plan(ItemEntry entry) {
    final url = _url(entry.item);
    if (url == null || !url.scheme.startsWith('http')) return const SkipStep();
    if (waitsForWifi(entry.item)) {
      return WaitStep(DateTime.now().toUtc().add(const Duration(minutes: 15)));
    }
    return const RunStep();
  }

  @override
  Future<void> run(ItemEntry entry) async {
    final item = entry.item;
    final url = _url(item)!;
    final dir = Directory(p.join(staging.path, item.id));
    if (dir.existsSync()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    // The session goes to yt-dlp as a file in the app cache, removed after
    // the run; never into the item.
    final session = Instagram.isInstagram(url) ? _igSession : null;
    final cookies = session == null
        ? null
        : File(p.join(staging.path, '${item.id}.cookies.txt'));
    try {
      if (YoutubePosts.postId(url) != null) {
        await _saveYoutubePost(item, url, dir);
        return;
      }
      // With the session the post itself says whether it has a video;
      // photo posts are saved without yt-dlp.
      final code = Instagram.shortcode(url);
      InstagramPost? post;
      var sessionEnded = false;
      if (session != null && code != null) {
        try {
          post = await pages.instagramPost(code, session);
        } on InstagramSignInNeeded {
          sessionEnded = true;
        } on BadResponse {
          // yt-dlp, the page and the embed view below.
        }
      }
      if (post != null &&
          !post.hasVideo &&
          (post.images.isNotEmpty || post.caption != null)) {
        await _savePost(item, url, post, dir);
        return;
      }
      if (cookies != null && !sessionEnded) {
        await cookies.writeAsString(Instagram.netscape(session!), flush: true);
      }
      if (videos.available && prefersYtDlp(url)) {
        try {
          final video = await videos.fetch(
            url.toString(),
            dir,
            cookies: cookies != null && cookies.existsSync() ? cookies : null,
            // "Download video" on an item overrides Never and
            // "Don't download".
            withVideo:
                forced.contains(item.id) ||
                videoMode != VideoMode.off && !item.skipVideo,
            onProgress: onProgress == null
                ? null
                : (pct) => onProgress!(item.id, pct),
          );
          await _saveVideo(item, video);
          return;
        } on DownloadFailed catch (e) {
          // Image posts and text tweets have no video: read the page.
          if (!e.noVideo) rethrow;
        }
      }
      if (post != null && (post.images.isNotEmpty || post.caption != null)) {
        await _savePost(item, url, post, dir);
        return;
      }
      await _savePage(item, url, dir, sessionEnded: sessionEnded);
    } finally {
      if (dir.existsSync()) await dir.delete(recursive: true);
      if (cookies != null && cookies.existsSync()) await cookies.delete();
    }
  }

  Future<void> _saveVideo(Item item, VideoFetch v) async {
    final subs = YtDlp.bestSubtitles(v.subtitles, v.language);
    final video = v.video;
    final thumb = v.thumbnail;
    await vault.saveFetched(
      item.id,
      files: [
        if (video != null)
          FetchedFile(
            path: video.path,
            name: 'video${p.extension(video.path)}',
            role: 'video',
            durationSec: v.durationSec,
          ),
        if (thumb != null)
          FetchedFile(
            path: thumb.path,
            name: 'thumb${p.extension(thumb.path)}',
            role: 'thumbnail',
          ),
        if (subs != null)
          FetchedFile(
            path: subs.path,
            name: p.basename(subs.path),
            role: 'subtitles',
            mime: 'text/vtt',
          ),
      ],
      content: v.toMarkdown(),
      info: v.info,
      source: {
        'title': v.title,
        'author': v.author,
        'publishedAt': v.publishedAt?.toIso8601String(),
        'durationSec': v.durationSec,
        'language': v.language,
      },
      kind: video != null || v.durationSec != null ? 'video' : null,
    );
  }

  /// The page of [url]; for Instagram posts the embed view when the post
  /// itself shows a login wall. Throws [DownloadFailed] when nothing
  /// readable came back, so the item can be retried instead of looking done.
  Future<FetchedPage> _page(Uri url, {bool sessionEnded = false}) async {
    FetchedPage? page;
    ProviderError? error;
    try {
      page = await pages.fetch(url);
    } on BadResponse catch (e) {
      error = e;
    }
    final embed = PageFetcher.instagramEmbed(url);
    if (embed != null && (page == null || !PageFetcher.readable(page))) {
      try {
        final (html, finalUrl) = await pages.fetchHtml(embed);
        final post = PageFetcher.extractInstagramEmbed(html, finalUrl);
        if (PageFetcher.readable(post)) return post;
      } on BadResponse catch (e) {
        error = e;
      }
      throw DownloadFailed(
        sessionEnded
            ? instagramSessionEnded
            : '$instagramSignIn${error == null ? '' : ' (${error.message})'}',
      );
    }
    if (page == null) throw error!;
    if (!PageFetcher.readable(page)) {
      throw const DownloadFailed('Nothing readable at this link');
    }
    return page;
  }

  /// Downloads [url] to [target]; returns its MIME type and extension.
  Future<(String, String)?> _image(String url, File target) async {
    final mime = await pages.downloadImage(url, target);
    if (mime == null) return null;
    final ext = switch (mime) {
      'image/png' => '.png',
      'image/webp' => '.webp',
      'image/gif' => '.gif',
      _ => '.jpg',
    };
    return (mime, ext);
  }

  Future<void> _savePage(
    Item item,
    Uri url,
    Directory dir, {
    bool sessionEnded = false,
  }) async {
    final page = await _page(url, sessionEnded: sessionEnded);
    // A post's picture is content (moodboard); a page's is a preview.
    final post = PageFetcher.instagramEmbed(url) != null;
    final files = <FetchedFile>[];
    final image = page.imageUrl;
    if (image != null) {
      final target = File(p.join(dir.path, 'thumb'));
      final got = await _image(image, target);
      if (got != null) {
        final (mime, ext) = got;
        files.add(
          FetchedFile(
            path: target.path,
            name: post ? 'image$ext' : 'thumb$ext',
            role: post ? 'image' : 'thumbnail',
            mime: mime,
          ),
        );
      }
    }
    final markdown = page.toMarkdown();
    await vault.saveFetched(
      item.id,
      files: files,
      content: markdown,
      info: {
        'url': page.url.toString(),
        'title': ?page.title,
        'description': ?page.description,
        'siteName': ?page.siteName,
        'author': ?page.author,
        'publishedAt': ?page.publishedAt?.toIso8601String(),
        'image': ?page.imageUrl,
      },
      source: {
        'title': page.title,
        'author': page.author,
        'publishedAt': page.publishedAt?.toIso8601String(),
      },
      // A bare link to a readable page is an article.
      kind: post
          ? 'post'
          : item.kind == 'link' && page.text.length >= 500
          ? 'article'
          : null,
    );
  }

  /// An Instagram post read with the user's session: every picture of a
  /// carousel, the caption and the author.
  Future<void> _savePost(
    Item item,
    Uri url,
    InstagramPost post,
    Directory dir,
  ) async {
    await vault.saveFetched(
      item.id,
      files: await _pictures(post.images, dir),
      content: Instagram.markdown(post),
      info: {
        'url': url.toString(),
        'title': post.title,
        'author': ?post.username,
        'description': ?post.caption,
        'publishedAt': ?post.takenAt?.toIso8601String(),
        'images': post.images.length,
      },
      source: {
        'title': post.title,
        'author': post.username,
        'publishedAt': post.takenAt?.toIso8601String(),
      },
      kind: 'post',
    );
  }

  /// A YouTube community post: text, pictures, attached video or poll.
  Future<void> _saveYoutubePost(Item item, Uri url, Directory dir) async {
    final (html, finalUrl) = await pages.fetchHtml(url);
    final post = YoutubePosts.parse(html);
    if (post == null) {
      throw DownloadFailed(
        finalUrl.host.startsWith('consent.')
            ? 'YouTube asked for cookie consent instead of the post'
            : 'No post at this link (removed or private)',
      );
    }
    await vault.saveFetched(
      item.id,
      files: await _pictures(post.images, dir),
      content: YoutubePosts.markdown(post, url),
      info: {
        'url': url.toString(),
        'title': post.title,
        'author': ?post.author,
        'description': ?post.text,
        'published': ?post.published,
        'images': post.images.length,
        'videoId': ?post.videoId,
      },
      source: {'title': post.title, 'author': post.author},
      kind: 'post',
    );
  }

  /// Downloads up to [maxPostImages] pictures of a post as `image<n>.<ext>`.
  Future<List<FetchedFile>> _pictures(
    List<String> images,
    Directory dir,
  ) async {
    final files = <FetchedFile>[];
    for (final (i, image) in images.take(maxPostImages).indexed) {
      final target = File(p.join(dir.path, 'image$i'));
      final got = await _image(image, target);
      if (got == null) continue;
      final (mime, ext) = got;
      final n = images.length > 1 ? '${i + 1}' : '';
      files.add(
        FetchedFile(
          path: target.path,
          name: 'image$n$ext',
          role: 'image',
          mime: mime,
        ),
      );
    }
    return files;
  }
}
