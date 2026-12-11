/// Web pages: metadata and readable text, in Dart (no Python needed).
library;

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html;

import '../providers/llm.dart';
import 'instagram.dart';
import '../providers/web/web_search.dart';

/// What a page says about itself, plus its main text.
class FetchedPage {
  const FetchedPage({
    required this.url,
    this.title,
    this.description,
    this.siteName,
    this.author,
    this.publishedAt,
    this.imageUrl,
    this.text = '',
  });

  /// Final URL after redirects.
  final Uri url;
  final String? title;
  final String? description;
  final String? siteName;
  final String? author;
  final DateTime? publishedAt;
  final String? imageUrl;

  /// Main text as light Markdown: `##` headings, `-` list items, `>` quotes.
  final String text;

  /// `content.md`: title, then the text (or the description when the page
  /// has no readable body).
  String toMarkdown() {
    final b = StringBuffer();
    if (title != null) b.writeln('# $title\n');
    final meta = [?siteName, ?author].join(' · ');
    if (meta.isNotEmpty) b.writeln('$meta\n');
    var body = text.trim().length >= 200 ? text : (description ?? text);
    // Pages repeat their title as the first heading.
    if (title != null && body.startsWith('## $title')) {
      body = body.substring('## $title'.length);
    }
    b.writeln(body.trim());
    return b.toString().trim();
  }
}

class PageFetcher {
  PageFetcher({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  /// A mobile browser: many sites serve an empty shell or a block page to
  /// unknown clients. No user data is sent.
  static const userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36';

  static const maxBytes = 5 * 1024 * 1024;

  /// Downloads [url] and extracts it. Throws [NetworkError] when offline and
  /// [BadResponse] for HTTP errors or non-HTML responses.
  Future<FetchedPage> fetch(Uri url) async {
    final (html, finalUrl) = await fetchHtml(url);
    return extract(html, finalUrl);
  }

  /// The decoded HTML of [url] and the URL after redirects.
  Future<(String, Uri)> fetchHtml(Uri url) async {
    final Response<List<int>> res;
    try {
      res = await _dio.getUri<List<int>>(
        url,
        options: Options(
          headers: {
            'User-Agent': userAgent,
            'Accept': 'text/html,application/xhtml+xml;q=0.9,*/*;q=0.5',
            'Accept-Language': 'uk,en;q=0.8',
          },
          responseType: ResponseType.bytes,
          validateStatus: (_) => true,
          receiveTimeout: const Duration(seconds: 30),
          maxRedirects: 10,
        ),
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.badCertificate) {
        throw BadResponse('Bad TLS certificate: ${url.host}');
      }
      throw NetworkError(e.message ?? e.type.name);
    }
    final status = res.statusCode ?? 0;
    if (status >= 400) throw BadResponse('HTTP $status from ${url.host}');
    final type = res.headers.value(HttpHeaders.contentTypeHeader) ?? '';
    if (type.isNotEmpty && !type.contains('html') && !type.contains('xml')) {
      throw BadResponse('Not a web page ($type)');
    }
    final bytes = res.data ?? const <int>[];
    final body = String.fromCharCodes(
      bytes.length > maxBytes ? bytes.sublist(0, maxBytes) : bytes,
    );
    return (_decode(bytes, type, body), res.realUri);
  }

  /// Whether the page gave anything worth keeping (not a login wall).
  static bool readable(FetchedPage page) =>
      page.text.trim().length >= 80 ||
      (page.description?.trim().length ?? 0) >= 20 ||
      page.imageUrl != null;

  /// `instagram.com/p|reel|tv/<code>/embed/captioned/`: Instagram shows
  /// photo posts to logged-out visitors only in this embed view.
  static Uri? instagramEmbed(Uri url) {
    final host = url.host.toLowerCase();
    if (!host.endsWith('instagram.com')) return null;
    final s = url.pathSegments.where((x) => x.isNotEmpty).toList();
    final i = s.indexWhere((x) => x == 'p' || x == 'reel' || x == 'tv');
    if (i < 0 || i + 1 >= s.length) return null;
    return Uri.https('www.instagram.com', '/p/${s[i + 1]}/embed/captioned/');
  }

  /// Caption, author and picture of an Instagram embed page.
  static FetchedPage extractInstagramEmbed(String source, Uri url) {
    final doc = html.parse(source);
    final img = doc.querySelector('img.EmbeddedMediaImage');
    var image = img?.attributes['src'];
    final user =
        doc.querySelector('.UsernameText')?.text.trim() ??
        doc.querySelector('.CaptionUsername')?.text.trim();
    String? caption;
    final cap = doc.querySelector('.Caption');
    if (cap != null) {
      cap
          .querySelectorAll('.CaptionUsername, .CaptionComments')
          .forEach((e) => e.remove());
      for (final br in cap.querySelectorAll('br')) {
        br.replaceWith(Text('\n'));
      }
      caption = cap.text
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .join('\n');
    }
    // Newer embeds carry the post as (escaped) JSON instead.
    final json = source.replaceAll(r'\"', '"').replaceAll(r'\/', '/');
    image ??= RegExp(r'"display_url":"([^"]+)"').firstMatch(json)?.group(1);
    if (caption == null || caption.isEmpty) {
      final m = RegExp(
        r'"edge_media_to_caption":\{"edges":\[\{"node":\{"text":"((?:[^"\\]|\\.)*)"',
      ).firstMatch(json);
      if (m != null) {
        try {
          caption = jsonDecode('"${m.group(1)}"') as String;
        } on FormatException {
          caption = m.group(1);
        }
      }
    }
    final text = caption ?? '';
    return FetchedPage(
      url: url,
      title: user == null ? 'Instagram' : 'Instagram: $user',
      siteName: 'Instagram',
      author: user,
      description: text.isEmpty ? null : text,
      imageUrl: image,
      text: text,
    );
  }

  /// One Instagram post through the website's API with the user's own
  /// session [cookies]. Throws [InstagramSignInNeeded] when the session is
  /// not accepted, [BadResponse] / [NetworkError] otherwise.
  Future<InstagramPost> instagramPost(String shortcode, String cookies) async {
    final Response<Object?> res;
    try {
      res = await _dio.getUri<Object?>(
        Instagram.infoUrl(shortcode),
        options: Options(
          headers: {
            'User-Agent': userAgent,
            ...Instagram.apiHeaders(cookies, shortcode),
          },
          responseType: ResponseType.json,
          validateStatus: (_) => true,
          receiveTimeout: const Duration(seconds: 30),
          // A login redirect means the session ended.
          followRedirects: false,
        ),
      );
    } on DioException catch (e) {
      throw NetworkError(e.message ?? e.type.name);
    }
    final status = res.statusCode ?? 0;
    final data = res.data;
    final body = data is Map ? data.cast<String, Object?>() : null;
    if (status == 401 ||
        status == 403 ||
        (status >= 300 && status < 400) ||
        body?['require_login'] == true ||
        body?['message'] == 'login_required') {
      throw const InstagramSignInNeeded();
    }
    if (status == 429) throw const BadResponse('Instagram: too many requests');
    if (status >= 400 || body == null) {
      throw BadResponse('HTTP $status from Instagram');
    }
    final post = Instagram.parseInfo(shortcode, body);
    if (post == null) throw const BadResponse('Instagram sent no post');
    return post;
  }

  /// Downloads an image (the page's `og:image`) to [target]. Returns the
  /// MIME type, or null when it is not an image or too big.
  Future<String?> downloadImage(String url, File target) async {
    try {
      final res = await _dio.get<List<int>>(
        url,
        options: Options(
          headers: {'User-Agent': userAgent},
          responseType: ResponseType.bytes,
          validateStatus: (s) => s != null && s < 400,
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      final type = res.headers.value(HttpHeaders.contentTypeHeader) ?? '';
      final data = res.data;
      if (!type.startsWith('image/') || data == null) return null;
      if (data.length > maxBytes) return null;
      await target.writeAsBytes(data, flush: true);
      return type.split(';').first.trim();
    } on DioException {
      return null;
    }
  }

  static String _decode(List<int> bytes, String contentType, String latin1) {
    final declared = RegExp(r'charset=["\x27]?([\w-]+)', caseSensitive: false)
        .firstMatch(
          '$contentType ${latin1.substring(0, latin1.length.clamp(0, 2048))}',
        );
    final charset = declared?.group(1)?.toLowerCase() ?? 'utf-8';
    if (charset == 'windows-1251' || charset == 'cp1251') {
      return String.fromCharCodes(bytes.map(_cp1251));
    }
    if (charset.contains('8859-1') || charset == 'latin1') return latin1;
    return const Utf8Codec(allowMalformed: true).decode(bytes);
  }

  static int _cp1251(int b) {
    if (b < 0x80) return b;
    if (b >= 0xC0) return 0x410 + (b - 0xC0);
    const table = {
      0xA8: 0x401, 0xB8: 0x451, 0xAA: 0x404, 0xBA: 0x454, // Ё ё Є є
      0xAF: 0x407, 0xBF: 0x457, 0xB2: 0x406, 0xB3: 0x456, // Ї ї І і
      0xA5: 0x490, 0xB4: 0x491, 0xAB: 0xAB, 0xBB: 0xBB, // Ґ ґ « »
      0x96: 0x2013, 0x97: 0x2014, 0x85: 0x2026, 0xA0: 0xA0,
    };
    return table[b] ?? 0xFFFD;
  }

  // ------------------------------------------------------------ extraction

  static const _drop = {
    'script', 'style', 'noscript', 'template', 'svg', 'canvas', 'iframe', //
    'nav', 'header', 'footer', 'aside', 'form', 'button', 'select',
    'input', 'dialog', 'figure', 'picture', 'video', 'audio',
  };

  /// Class or id words of page chrome. Matched as whole words, so random
  /// ids such as Wikipedia's `mwNav0` do not count.
  static final _noise = RegExp(
    r'(^|[\s_-])(comments?|share|sharing|social|related|promo|ads?|advert\w*|'
    r'banner|cookies?|subscribe|newsletter|sidebar|breadcrumbs?|footer|'
    r'header|menu|nav|navbar|navigation|popup|modal)($|[\s_-])',
    caseSensitive: false,
  );

  static const _keep = {
    'body', 'html', 'main', 'article', 'p', 'li', 'blockquote', 'pre', //
    'h1', 'h2', 'h3', 'h4',
  };

  /// Metadata from `<meta>` / JSON-free heuristics and the main text: the
  /// element whose paragraphs hold the most text.
  static FetchedPage extract(String source, Uri url) {
    final doc = html.parse(source);

    String? meta(List<String> keys) {
      for (final k in keys) {
        for (final el in doc.querySelectorAll('meta')) {
          final name = el.attributes['property'] ?? el.attributes['name'];
          if (name?.toLowerCase() != k) continue;
          final v = el.attributes['content']?.trim();
          if (v != null && v.isNotEmpty) return JsonWebSearch.plain(v);
        }
      }
      return null;
    }

    final title =
        meta(['og:title', 'twitter:title']) ??
        _text(doc.querySelector('title'));
    final published = meta([
      'article:published_time',
      'og:published_time',
      'datepublished',
      'pubdate',
    ]);
    final timeTag = doc.querySelector('time[datetime]')?.attributes['datetime'];
    final image = meta(['og:image', 'og:image:url', 'twitter:image']);

    for (final el in doc.querySelectorAll(_drop.join(','))) {
      el.remove();
    }
    for (final el in doc.querySelectorAll('[class], [id]').toList()) {
      if (_keep.contains(el.localName)) continue;
      final key = '${el.className} ${el.id}';
      if (_noise.hasMatch(key) && _text(el).length < 600) el.remove();
    }

    final root = _mainElement(doc);
    final text = root == null ? '' : _markdown(root);

    return FetchedPage(
      url: url,
      title: title.isEmpty ? null : title,
      description: meta([
        'og:description',
        'description',
        'twitter:description',
      ]),
      siteName: meta(['og:site_name', 'application-name']),
      author: meta(['author', 'article:author', 'twitter:creator']),
      publishedAt: DateTime.tryParse(published ?? timeTag ?? '')?.toUtc(),
      imageUrl: image == null ? null : url.resolve(image).toString(),
      text: text.length > 100000 ? '${text.substring(0, 100000)}…' : text,
    );
  }

  static String _text(Element? e) =>
      e == null ? '' : e.text.replaceAll(RegExp(r'\s+'), ' ').trim();

  static Element? _mainElement(Document doc) {
    // Every paragraph adds its (link-discounted) length to all ancestors.
    // An ancestor scores that sum times the share of its text that is
    // paragraphs: the article wins over both a single section of it and
    // the whole page with menus and related links.
    final inParagraphs = <Element, double>{};
    for (final p in doc.querySelectorAll('p, pre, blockquote')) {
      final t = _text(p);
      if (t.length < 25) continue;
      final links = p
          .querySelectorAll('a')
          .fold<int>(0, (n, a) => n + _text(a).length);
      final score = t.length * (1 - links / t.length);
      for (var e = p.parent; e != null; e = e.parent) {
        inParagraphs[e] = (inParagraphs[e] ?? 0) + score;
      }
    }
    Element? best;
    var bestScore = 0.0;
    inParagraphs.forEach((el, sum) {
      if (sum < 150) return;
      final total = _text(el).length;
      if (total == 0) return;
      final density = (sum / total).clamp(0.0, 1.0);
      var score = sum * density;
      if (el.localName == 'article' || el.localName == 'main') score *= 1.1;
      if (score > bestScore) {
        bestScore = score;
        best = el;
      }
    });
    return best ?? doc.body;
  }

  static const _inline = {
    'a', 'b', 'i', 'em', 'strong', 'span', 'code', 'small', 'sup', 'sub', //
    'mark', 'abbr', 'cite', 'q', 'u', 's', 'time', 'br', 'img', 'label',
  };

  static String _markdown(Element root) {
    final out = <String>[];
    void walk(Element el) {
      for (final c in el.children) {
        final tag = c.localName ?? '';
        switch (tag) {
          case 'h1' || 'h2' || 'h3' || 'h4':
            final t = _text(c);
            if (t.isNotEmpty) out.add('## $t');
          case 'p' || 'pre':
            final t = _text(c);
            if (t.isNotEmpty) out.add(t);
          case 'blockquote':
            final t = _text(c);
            if (t.isNotEmpty) out.add('> $t');
          case 'li':
            final t = _text(c);
            if (t.isNotEmpty) out.add('- $t');
          default:
            if (_inline.contains(tag)) break;
            final before = out.length;
            walk(c);
            // A wrapper with text but without block children.
            if (out.length == before) {
              final t = _text(c);
              if (t.length >= 40) out.add(t);
            }
        }
      }
    }

    walk(root);
    // Collapse exact repeats (menus or captions rendered twice).
    final seen = <String>{};
    return out.where(seen.add).join('\n\n');
  }
}
