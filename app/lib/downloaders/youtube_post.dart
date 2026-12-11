/// YouTube community posts (`youtube.com/post/<id>`). yt-dlp has no
/// extractor for them ("This channel does not have a … tab"), so the post is
/// read from the page's `ytInitialData`.
library;

import 'dart:convert';

/// Text, pictures and attachments of one community post.
class YoutubePost {
  const YoutubePost({
    required this.id,
    this.author,
    this.text,
    this.published,
    this.images = const [],
    this.videoId,
    this.videoTitle,
    this.poll = const [],
  });

  final String id;
  final String? author;

  /// The post text with full links (YouTube shortens them on the page).
  final String? text;

  /// As YouTube shows it ("1 day ago"): the page gives no exact date.
  final String? published;

  /// Largest version of each picture.
  final List<String> images;

  /// A video attached to the post.
  final String? videoId;
  final String? videoTitle;

  /// Choices of an attached poll.
  final List<String> poll;

  String get title => author == null ? 'YouTube post' : 'YouTube: $author';

  bool get isEmpty =>
      (text?.trim().isEmpty ?? true) &&
      images.isEmpty &&
      videoId == null &&
      poll.isEmpty;
}

abstract final class YoutubePosts {
  /// The post id of a community post link, or null for anything else:
  /// `/post/<id>`, and `/channel/<c>/community?lb=<id>` or
  /// `/@handle/community|posts?lb=<id>`.
  static String? postId(Uri url) {
    final host = url.host.toLowerCase();
    if (host != 'youtube.com' && !host.endsWith('.youtube.com')) return null;
    final s = url.pathSegments.where((x) => x.isNotEmpty).toList();
    if (s.length >= 2 && s[0] == 'post') return s[1];
    final lb = url.queryParameters['lb'];
    if (lb != null &&
        lb.isNotEmpty &&
        s.isNotEmpty &&
        (s.last == 'community' || s.last == 'posts')) {
      return lb;
    }
    return null;
  }

  /// The post in a page's HTML (desktop or mobile), or null when the page
  /// has none (removed post, consent page).
  static YoutubePost? parse(String html) {
    final data = initialData(html);
    if (data == null) return null;
    final r = _find(data, 'backstagePostRenderer');
    if (r is! Map) return null;
    final attachment = r['backstageAttachment'];
    final video = _find(attachment, 'videoRenderer');
    final post = YoutubePost(
      id: '${r['postId'] ?? ''}',
      author: _nonEmpty(_text(r['authorText'])),
      text: _nonEmpty(_text(r['contentText'], links: true)),
      published: _nonEmpty(_text(r['publishedTimeText'])),
      images: [
        for (final img in _findAll(attachment, 'backstageImageRenderer'))
          ?_largest(img),
      ],
      videoId: video is Map ? video['videoId'] as String? : null,
      videoTitle: video is Map ? _nonEmpty(_text(video['title'])) : null,
      poll: [
        for (final c in _findAll(
          attachment,
          'pollRenderer',
        ).expand((p) => p['choices'] is List ? p['choices'] as List : const []))
          if (c is Map) ?_nonEmpty(_text(c['text'])),
      ],
    );
    return post.isEmpty ? null : post;
  }

  /// `content.md` of a post.
  static String markdown(YoutubePost post, Uri url) {
    final b = StringBuffer('# ${post.title}\n\n');
    b.writeln('${['YouTube', ?post.published].join(' · ')}\n');
    if (post.text != null) b.writeln('${post.text!.trim()}\n');
    if (post.videoId != null) {
      final title = post.videoTitle ?? 'Video';
      b.writeln('$title: https://www.youtube.com/watch?v=${post.videoId}\n');
    }
    if (post.poll.isNotEmpty) {
      b.writeln('Poll:');
      for (final c in post.poll) {
        b.writeln('- $c');
      }
    }
    return b.toString().trim();
  }

  /// `ytInitialData` of a page: a JSON literal on the desktop site, a
  /// JS string with `\xNN` escapes on the mobile one.
  static Object? initialData(String html) {
    final m = RegExp(r'ytInitialData\s*=\s*').firstMatch(html);
    if (m == null) return null;
    final i = m.end;
    if (i >= html.length) return null;
    try {
      if (html[i] == "'" || html[i] == '"') {
        final (s, _) = _jsString(html, i);
        return jsonDecode(s);
      }
      if (html[i] != '{') return null;
      final end = _objectEnd(html, i);
      if (end < 0) return null;
      return jsonDecode(html.substring(i, end));
    } on FormatException {
      return null;
    }
  }

  /// The JS string literal starting with the quote at [start], unescaped,
  /// and the index after its closing quote.
  static (String, int) _jsString(String s, int start) {
    final quote = s[start];
    final b = StringBuffer();
    var i = start + 1;
    while (i < s.length && s[i] != quote) {
      final c = s[i];
      if (c != r'\' || i + 1 >= s.length) {
        b.write(c);
        i++;
        continue;
      }
      final n = s[i + 1];
      switch (n) {
        case 'x':
          b.writeCharCode(int.parse(s.substring(i + 2, i + 4), radix: 16));
          i += 4;
        case 'u':
          b.writeCharCode(int.parse(s.substring(i + 2, i + 6), radix: 16));
          i += 6;
        default:
          b.write(switch (n) {
            'n' => '\n',
            't' => '\t',
            'r' => '\r',
            'b' => '\b',
            'f' => '\f',
            'v' => '\v',
            '0' => '\x00',
            _ => n,
          });
          i += 2;
      }
    }
    if (i >= s.length) throw const FormatException('Unterminated string');
    return (b.toString(), i + 1);
  }

  /// Index after the `}` matching the `{` at [start], or -1.
  static int _objectEnd(String s, int start) {
    var depth = 0;
    var inString = false;
    for (var i = start; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (inString) {
        if (c == 0x5c) {
          i++;
        } else if (c == 0x22) {
          inString = false;
        }
      } else if (c == 0x22) {
        inString = true;
      } else if (c == 0x7b) {
        depth++;
      } else if (c == 0x7d) {
        depth--;
        if (depth == 0) return i + 1;
      }
    }
    return -1;
  }

  static Object? _find(Object? node, String key) {
    if (node is Map) {
      if (node.containsKey(key)) return node[key];
      for (final v in node.values) {
        final r = _find(v, key);
        if (r != null) return r;
      }
    } else if (node is List) {
      for (final v in node) {
        final r = _find(v, key);
        if (r != null) return r;
      }
    }
    return null;
  }

  static Iterable<Map<dynamic, dynamic>> _findAll(
    Object? node,
    String key,
  ) sync* {
    if (node is Map) {
      for (final e in node.entries) {
        if (e.key == key && e.value is Map) {
          yield e.value as Map;
        } else {
          yield* _findAll(e.value, key);
        }
      }
    } else if (node is List) {
      for (final v in node) {
        yield* _findAll(v, key);
      }
    }
  }

  /// `simpleText` or joined `runs`; with [links], shortened link texts are
  /// replaced by their targets.
  static String? _text(Object? t, {bool links = false}) {
    if (t is! Map) return null;
    if (t['simpleText'] is String) return t['simpleText'] as String;
    final runs = t['runs'];
    if (runs is! List) return null;
    final b = StringBuffer();
    for (final r in runs) {
      if (r is! Map) continue;
      final text = '${r['text'] ?? ''}';
      b.write(links ? _linkTarget(r) ?? text : text);
    }
    return b.toString();
  }

  /// The external URL a run links to; YouTube wraps them in
  /// `youtube.com/redirect?q=<url>`.
  static String? _linkTarget(Map<dynamic, dynamic> run) {
    final nav = run['navigationEndpoint'];
    if (nav is! Map) return null;
    final endpoint = nav['urlEndpoint'];
    final raw = endpoint is Map ? endpoint['url'] : _find(nav, 'url');
    if (raw is! String || !raw.startsWith('http')) return null;
    final u = Uri.tryParse(raw);
    if (u == null) return null;
    if (u.path == '/redirect') return u.queryParameters['q'];
    return raw;
  }

  static String? _largest(Map<dynamic, dynamic> image) {
    final thumbs = _find(image, 'thumbnails');
    if (thumbs is! List || thumbs.isEmpty) return null;
    Map<dynamic, dynamic>? best;
    for (final t in thumbs.whereType<Map<dynamic, dynamic>>()) {
      final w = (t['width'] as num?) ?? 0;
      if (best == null || w >= ((best['width'] as num?) ?? 0)) best = t;
    }
    final url = best?['url'];
    if (url is! String) return null;
    return url.startsWith('//') ? 'https:$url' : url;
  }

  static String? _nonEmpty(String? s) =>
      s == null || s.trim().isEmpty ? null : s;
}
