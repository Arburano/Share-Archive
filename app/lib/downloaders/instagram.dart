/// Instagram with the user's own session (cookies from signing in to their
/// own account in the app). Photo posts are not shown to logged-out
/// visitors; with the session the post comes from Instagram's web API,
/// the same request the website makes. See ADR-0012.
library;

import 'dart:convert';

/// Instagram did not accept the saved session (signed out, expired).
final class InstagramSignInNeeded implements Exception {
  const InstagramSignInNeeded();

  @override
  String toString() => 'Instagram sign-in needed';
}

/// Caption, author and pictures of one post.
class InstagramPost {
  const InstagramPost({
    required this.code,
    this.username,
    this.fullName,
    this.caption,
    this.takenAt,
    this.images = const [],
    this.hasVideo = false,
  });

  final String code;
  final String? username;
  final String? fullName;
  final String? caption;
  final DateTime? takenAt;

  /// Largest version of each picture (all slides of a carousel).
  final List<String> images;

  /// The post (or a slide) is a video: yt-dlp downloads it.
  final bool hasVideo;

  String get title => username == null ? 'Instagram' : 'Instagram: $username';
}

abstract final class Instagram {
  /// The website's public app id, sent by instagram.com itself.
  static const appId = '936619743392459';

  static const _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';

  static bool isInstagram(Uri url) {
    final host = url.host.toLowerCase();
    return host == 'instagram.com' || host.endsWith('.instagram.com');
  }

  /// `instagram.com/p|reel|reels|tv/<code>/` → `<code>`.
  static String? shortcode(Uri url) {
    if (!isInstagram(url)) return null;
    final s = url.pathSegments.where((x) => x.isNotEmpty).toList();
    final i = s.indexWhere(
      (x) => const {'p', 'reel', 'reels', 'tv'}.contains(x),
    );
    if (i < 0 || i + 1 >= s.length) return null;
    final code = s[i + 1];
    return RegExp(r'^[\w-]+$').hasMatch(code) ? code : null;
  }

  /// The numeric media id hidden in a shortcode (base64 digits).
  static BigInt mediaId(String shortcode) {
    // Longer codes (private posts) carry extra characters after the id.
    final code = shortcode.length > 11 ? shortcode.substring(0, 11) : shortcode;
    var id = BigInt.zero;
    for (final ch in code.split('')) {
      final digit = _alphabet.indexOf(ch);
      if (digit < 0) throw FormatException('Not a shortcode: $shortcode');
      id = id * BigInt.from(64) + BigInt.from(digit);
    }
    return id;
  }

  static Uri infoUrl(String shortcode) => Uri.https(
    'www.instagram.com',
    '/api/v1/media/${mediaId(shortcode)}/info/',
  );

  /// Headers of the website's own API requests, with the session.
  static Map<String, String> apiHeaders(String cookies, String shortcode) => {
    'Cookie': cookies,
    'X-IG-App-ID': appId,
    'X-ASBD-ID': '198387',
    'X-IG-WWW-Claim': '0',
    'X-Requested-With': 'XMLHttpRequest',
    'X-CSRFToken': ?cookieValue(cookies, 'csrftoken'),
    'Origin': 'https://www.instagram.com',
    'Referer': 'https://www.instagram.com/p/$shortcode/',
    'Accept': '*/*',
  };

  /// The post in a `media/<id>/info/` answer, or null.
  static InstagramPost? parseInfo(String code, Map<String, Object?> json) {
    final items = json['items'];
    if (items is! List || items.isEmpty || items.first is! Map) return null;
    final item = (items.first as Map).cast<String, Object?>();
    final user = (item['user'] as Map?)?.cast<String, Object?>();
    final caption = (item['caption'] as Map?)?['text'];
    final taken = item['taken_at'];
    final slides = [
      for (final m in (item['carousel_media'] as List?) ?? [item])
        if (m is Map) m.cast<String, Object?>(),
    ];
    final images = <String>[];
    var video = false;
    for (final m in slides) {
      if (m['video_versions'] is List &&
          (m['video_versions'] as List).isNotEmpty) {
        video = true;
      }
      final best = _largest(m['image_versions2']);
      if (best != null) images.add(best);
    }
    return InstagramPost(
      code: code,
      username: user?['username'] as String?,
      fullName: _s(user?['full_name']),
      caption: _s(caption),
      takenAt: taken is num
          ? DateTime.fromMillisecondsSinceEpoch(
              (taken * 1000).round(),
              isUtc: true,
            )
          : null,
      images: images,
      hasVideo: video,
    );
  }

  static String? _largest(Object? versions) {
    final list = versions is Map ? versions['candidates'] : null;
    if (list is! List) return null;
    String? url;
    var best = -1;
    for (final c in list.whereType<Map<Object?, Object?>>()) {
      final w = (c['width'] as num?)?.toInt() ?? 0;
      final u = c['url'];
      if (u is String && w > best) {
        best = w;
        url = u;
      }
    }
    return url;
  }

  static String? _s(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  /// Normalizes what the user gave into a `Cookie` header: a header
  /// (`a=b; c=d`), a Netscape `cookies.txt`, or a browser's JSON export.
  /// Only instagram.com cookies are kept. Empty when nothing usable.
  static String normalizeCookies(String raw) {
    final text = raw.trim();
    final pairs = <String, String>{};
    if (text.startsWith('[')) {
      try {
        for (final c
            in (jsonDecode(text) as List).whereType<Map<Object?, Object?>>()) {
          final domain = '${c['domain'] ?? '.instagram.com'}';
          final name = c['name'];
          final value = c['value'];
          if (domain.contains('instagram.com') &&
              name is String &&
              value is String) {
            pairs[name] = value;
          }
        }
      } on FormatException {
        return '';
      }
    } else if (text.contains('\t')) {
      for (final line in const LineSplitter().convert(text)) {
        var l = line.trim();
        // curl marks HttpOnly cookies with this prefix.
        if (l.startsWith('#HttpOnly_')) l = l.substring('#HttpOnly_'.length);
        if (l.isEmpty || l.startsWith('#')) continue;
        final f = l.split('\t');
        if (f.length >= 7 && f[0].contains('instagram.com')) {
          pairs[f[5]] = f[6];
        }
      }
    } else {
      var header = text;
      if (header.toLowerCase().startsWith('cookie:')) {
        header = header.substring('cookie:'.length);
      }
      for (final part in header.split(';')) {
        final i = part.indexOf('=');
        if (i <= 0) continue;
        pairs[part.substring(0, i).trim()] = part.substring(i + 1).trim();
      }
    }
    pairs.removeWhere(
      (k, v) => k.isEmpty || v.isEmpty || k.contains(RegExp(r'\s')),
    );
    return [for (final e in pairs.entries) '${e.key}=${e.value}'].join('; ');
  }

  /// A logged-in session has `sessionid`.
  static bool hasSession(String cookies) =>
      cookieValue(cookies, 'sessionid') != null;

  static String? cookieValue(String cookies, String name) {
    for (final part in cookies.split(';')) {
      final i = part.indexOf('=');
      if (i > 0 && part.substring(0, i).trim() == name) {
        final v = part.substring(i + 1).trim();
        return v.isEmpty ? null : v;
      }
    }
    return null;
  }

  /// The session as a Netscape `cookies.txt` for yt-dlp's `--cookies`.
  static String netscape(String cookies, {DateTime? now}) {
    final expires =
        (now ?? DateTime.now())
            .add(const Duration(days: 365))
            .millisecondsSinceEpoch ~/
        1000;
    final b = StringBuffer('# Netscape HTTP Cookie File\n');
    for (final part in cookies.split(';')) {
      final i = part.indexOf('=');
      if (i <= 0) continue;
      final name = part.substring(0, i).trim();
      final value = part.substring(i + 1).trim();
      b.writeln(
        [
          '.instagram.com',
          'TRUE',
          '/',
          'TRUE',
          '$expires',
          name,
          value,
        ].join('\t'),
      );
    }
    return b.toString();
  }

  /// `content.md` of a post.
  static String markdown(InstagramPost post) {
    final b = StringBuffer('# ${post.title}\n\n');
    final meta = ['Instagram', ?post.fullName].join(' · ');
    b.writeln('$meta\n');
    if (post.caption != null) b.writeln(post.caption);
    return b.toString().trim();
  }
}
