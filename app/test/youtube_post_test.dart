import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/downloaders/video_downloader.dart';
import 'package:share_archive/downloaders/youtube_post.dart';
import 'package:share_archive/providers/llm.dart';

/// `ytInitialData` of a community post page, shaped like youtube.com's.
Map<String, Object?> postData({Map<String, Object?>? attachment}) => {
  'contents': {
    'twoColumnBrowseResultsRenderer': {
      'tabs': [
        {
          'tabRenderer': {
            'content': {
              'sectionListRenderer': {
                'contents': [
                  {
                    'itemSectionRenderer': {
                      'contents': [
                        {
                          'backstagePostThreadRenderer': {
                            'post': {
                              'backstagePostRenderer': {
                                'postId': 'Ugkx1',
                                'authorText': {
                                  'runs': [
                                    {'text': 'Channel "One"'},
                                  ],
                                },
                                'contentText': {
                                  'runs': [
                                    {'text': 'Proof {here}: '},
                                    {
                                      'text': 'https://example.org/arti...',
                                      'navigationEndpoint': {
                                        'urlEndpoint': {
                                          'url':
                                              'https://www.youtube.com/redirect?event=x&q=https%3A%2F%2Fexample.org%2Farticles%2F42%2F',
                                        },
                                      },
                                    },
                                    {'text': "\nIt's done"},
                                  ],
                                },
                                'publishedTimeText': {
                                  'runs': [
                                    {'text': '1 day ago'},
                                  ],
                                },
                                'backstageAttachment':
                                    attachment ??
                                    {
                                      'backstageImageRenderer': {
                                        'image': {
                                          'thumbnails': [
                                            {
                                              'url': '//yt3.ggpht.com/a=s288',
                                              'width': 288,
                                            },
                                            {
                                              'url': '//yt3.ggpht.com/a=s1448',
                                              'width': 1448,
                                            },
                                          ],
                                        },
                                      },
                                    },
                              },
                            },
                          },
                        },
                      ],
                    },
                  },
                ],
              },
            },
          },
        },
      ],
    },
  },
};

/// The desktop page: a JSON literal.
String desktopHtml(Map<String, Object?> data) =>
    '<html><script>var ytInitialData = ${jsonEncode(data)};</script>'
    '<script>var other = {};</script></html>';

/// The mobile page: a JS string with `\xNN` escapes.
String mobileHtml(Map<String, Object?> data) {
  final escaped = jsonEncode(data).replaceAllMapped(
    RegExp(r'''[{}"'\\]'''),
    (m) => '\\x${m[0]!.codeUnitAt(0).toRadixString(16).padLeft(2, '0')}',
  );
  return "<html><script>var ytInitialData = '$escaped';</script></html>";
}

void main() {
  test('post ids of community post links', () {
    expect(
      YoutubePosts.postId(Uri.parse('https://www.youtube.com/post/Ugkx1')),
      'Ugkx1',
    );
    expect(
      YoutubePosts.postId(
        Uri.parse('https://youtube.com/channel/UC1/community?lb=Ugkx2'),
      ),
      'Ugkx2',
    );
    expect(
      YoutubePosts.postId(Uri.parse('https://m.youtube.com/@a/posts?lb=U3')),
      'U3',
    );
    expect(
      YoutubePosts.postId(Uri.parse('https://youtube.com/watch?v=1')),
      isNull,
    );
    expect(
      YoutubePosts.postId(Uri.parse('https://example.com/post/1')),
      isNull,
    );
  });

  for (final (name, html) in [
    ('desktop', desktopHtml),
    ('mobile', mobileHtml),
  ]) {
    test('reads text, full links, author and picture ($name page)', () {
      final post = YoutubePosts.parse(html(postData()))!;
      expect(post.id, 'Ugkx1');
      expect(post.author, 'Channel "One"');
      expect(
        post.text,
        "Proof {here}: https://example.org/articles/42/\nIt's done",
      );
      expect(post.published, '1 day ago');
      expect(post.images, ['https://yt3.ggpht.com/a=s1448']);
      final md = YoutubePosts.markdown(
        post,
        Uri.parse('https://youtube.com/post/Ugkx1'),
      );
      expect(md, startsWith('# YouTube: Channel "One"'));
      expect(md, contains('https://example.org/articles/42/'));
    });
  }

  test('carousels, attached videos and polls', () {
    final images = YoutubePosts.parse(
      desktopHtml(
        postData(
          attachment: {
            'postMultiImageRenderer': {
              'images': [
                for (final n in ['a', 'b'])
                  {
                    'backstageImageRenderer': {
                      'image': {
                        'thumbnails': [
                          {'url': 'https://yt3.ggpht.com/$n', 'width': 1},
                        ],
                      },
                    },
                  },
              ],
            },
          },
        ),
      ),
    )!;
    expect(images.images, [
      'https://yt3.ggpht.com/a',
      'https://yt3.ggpht.com/b',
    ]);

    final video = YoutubePosts.parse(
      desktopHtml(
        postData(
          attachment: {
            'videoRenderer': {
              'videoId': 'abc',
              'title': {'simpleText': 'Talk'},
            },
          },
        ),
      ),
    )!;
    expect(video.videoId, 'abc');
    expect(
      YoutubePosts.markdown(video, Uri.parse('https://youtube.com/post/U')),
      contains('Talk: https://www.youtube.com/watch?v=abc'),
    );

    final poll = YoutubePosts.parse(
      desktopHtml(
        postData(
          attachment: {
            'pollRenderer': {
              'choices': [
                {
                  'text': {
                    'runs': [
                      {'text': 'Yes'},
                    ],
                  },
                },
                {
                  'text': {
                    'runs': [
                      {'text': 'No'},
                    ],
                  },
                },
              ],
            },
          },
        ),
      ),
    )!;
    expect(poll.poll, ['Yes', 'No']);
  });

  test('pages without a post give null', () {
    expect(YoutubePosts.parse('<html>consent</html>'), isNull);
    expect(YoutubePosts.parse('var ytInitialData = {"contents":{}};'), isNull);
  });

  test("yt-dlp's tab error means there is no video", () {
    final e = YtDlp.classify(
      'ERROR: [youtube:tab] post: This channel does not have a Ugkx1 tab',
    );
    expect(e, isA<DownloadFailed>());
    expect((e as DownloadFailed).noVideo, isTrue);
  });
}
