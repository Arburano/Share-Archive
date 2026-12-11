/// Source detection by URL. See the table in docs/ingestion.md.
library;

import 'youtube_post.dart';

/// Result of [detectSource].
class DetectedSource {
  const DetectedSource(this.platform, this.kind);

  /// One of `item.schema.json#/properties/source/properties/platform`.
  final String platform;

  /// One of `item.schema.json#/properties/kind`.
  final String kind;
}

final _urlPattern = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);

/// First http(s) URL in [text], without trailing punctuation.
Uri? firstUrl(String text) {
  final m = _urlPattern.firstMatch(text);
  if (m == null) return null;
  var s = m.group(0)!;
  while (s.isNotEmpty && '.,;:!?)]}»\''.contains(s[s.length - 1])) {
    s = s.substring(0, s.length - 1);
  }
  return Uri.tryParse(s);
}

/// True when [text] is nothing but a single URL.
bool isBareUrl(String text) {
  final t = text.trim();
  final u = firstUrl(t);
  return u != null && !t.contains(RegExp(r'\s')) && t.startsWith('http');
}

/// Detects platform and kind for [url].
DetectedSource detectSource(Uri url) {
  final host = url.host.toLowerCase().replaceFirst(RegExp(r'^(www|m)\.'), '');
  final path = url.path;
  bool hostIs(String h) => host == h || host.endsWith('.$h');

  if (hostIs('youtube.com') || host == 'youtu.be') {
    if (YoutubePosts.postId(url) != null) {
      return const DetectedSource('youtube', 'post');
    }
    return const DetectedSource('youtube', 'video');
  }
  if (hostIs('tiktok.com')) return const DetectedSource('tiktok', 'video');
  if (hostIs('instagram.com')) {
    return DetectedSource(
      'instagram',
      path.startsWith('/reel') ? 'video' : 'post',
    );
  }
  if (host.startsWith('pinterest.') ||
      host.contains('.pinterest.') ||
      host == 'pin.it') {
    return const DetectedSource('pinterest', 'image');
  }
  if (hostIs('reddit.com') || host == 'redd.it') {
    return const DetectedSource('reddit', 'post');
  }
  if (hostIs('x.com') || hostIs('twitter.com')) {
    return const DetectedSource('x', 'post');
  }
  if (host == 't.me' || hostIs('telegram.me')) {
    return const DetectedSource('telegram', 'post');
  }
  if (hostIs('chatgpt.com') ||
      hostIs('chat.openai.com') ||
      host == 'gemini.google.com' ||
      hostIs('claude.ai') ||
      hostIs('perplexity.ai')) {
    return const DetectedSource('ai_chat', 'answer');
  }
  return const DetectedSource('web', 'article');
}

/// Removes tracking parameters and the fragment; lowercases scheme and host.
Uri canonicalizeUrl(Uri url) {
  const drop = {'fbclid', 'gclid', 'igshid', 'si', 'feature', 'ref', 'ref_src'};
  final params = Map<String, String>.of(url.queryParameters)
    ..removeWhere((k, _) => k.startsWith('utm_') || drop.contains(k));
  return Uri(
    scheme: url.scheme.toLowerCase(),
    userInfo: url.userInfo.isEmpty ? null : url.userInfo,
    host: url.host.toLowerCase(),
    port: url.hasPort ? url.port : null,
    path: url.path,
    queryParameters: params.isEmpty ? null : params,
  );
}

/// Hosts of video and audio sites yt-dlp handles, beyond the platforms
/// above (they are saved as `web` / `link`).
const _ytDlpHosts = {
  'vimeo.com', 'twitch.tv', 'soundcloud.com', 'dailymotion.com', //
  'facebook.com', 'fb.watch', 'bilibili.com', 'rumble.com', 'ted.com',
  'coub.com', 'streamable.com', 'loom.com', 'kick.com', 'bandcamp.com',
  'mixcloud.com', 'threads.net', 'threads.com', 'bsky.app', 'vk.com',
  'vkvideo.ru', 'ok.ru', 'odysee.com', 'archive.org',
};

/// Whether `fetch` should try yt-dlp first (videos, reels, posts with
/// media); pages without a video fall back to the page fetcher.
bool prefersYtDlp(Uri url) {
  // yt-dlp has no extractor for community posts: they are read from the page.
  if (YoutubePosts.postId(url) != null) return false;
  final platform = detectSource(url).platform;
  if (const {
    'youtube',
    'tiktok',
    'instagram',
    'x',
    'reddit',
  }.contains(platform)) {
    return true;
  }
  final host = url.host.toLowerCase().replaceFirst(RegExp(r'^(www|m)\.'), '');
  return _ytDlpHosts.any((h) => host == h || host.endsWith('.$h'));
}
