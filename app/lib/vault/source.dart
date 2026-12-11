/// A described place to read news from and search in: typed view over
/// `sources/<id>.json` (schemas/source.schema.json, docs/discovery.md).
class Source {
  Source(this.json);

  final Map<String, Object?> json;

  String get id => json['id']! as String;

  /// `rss`, `youtube_channel`, `subreddit`, `hackernews`, `tg_channel`, …
  String get type => json['type']! as String;

  /// Feed URL, channel id, subreddit name or Telegram channel name.
  String get handle => json['handle']! as String;
  String get about => json['about'] as String? ?? '';

  /// `off`, `daily`, `weekly`. Anything but `off` shows in News.
  String get watch => json['watch'] as String? ?? 'off';
  bool get enabled => watch != 'off';

  /// Display name: the given name, or one made from the handle.
  String get name {
    final n = json['name'] as String?;
    if (n != null && n.trim().isNotEmpty) return n.trim();
    return switch (type) {
      'subreddit' => 'r/$handle',
      'hackernews' => 'Hacker News',
      'tg_channel' => '@$handle',
      'youtube_channel' => 'YouTube · $handle',
      _ => Uri.tryParse(handle)?.host.replaceFirst('www.', '') ?? handle,
    };
  }

  /// Types News can read without keys (docs/discovery.md).
  static const readable = {
    'rss',
    'site',
    'youtube_channel',
    'subreddit',
    'hackernews',
    'tg_channel',
  };
}
