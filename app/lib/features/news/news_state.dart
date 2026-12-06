import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../pipeline/digest.dart';
import '../../providers/feeds/feed_reader.dart';
import '../../providers/llm.dart';
import '../../vault/source.dart';
import '../common/pipeline.dart';
import '../common/providers.dart';

/// Ready-made sources offered when News is empty.
const sourcePresets = <({String type, String handle, String name})>[
  (type: 'hackernews', handle: 'front_page', name: 'Hacker News'),
  (
    type: 'rss',
    handle: 'https://www.theverge.com/rss/index.xml',
    name: 'The Verge',
  ),
  (
    type: 'rss',
    handle: 'https://feeds.arstechnica.com/arstechnica/index',
    name: 'Ars Technica',
  ),
  (type: 'subreddit', handle: 'LocalLLaMA', name: 'r/LocalLLaMA'),
  (
    type: 'rss',
    handle: 'https://www.pravda.com.ua/rss/',
    name: 'Українська правда',
  ),
  (type: 'rss', handle: 'https://dou.ua/feed/', name: 'DOU'),
];

/// Sources from `Inbox/sources/`.
final sourcesProvider = AsyncNotifierProvider<SourcesNotifier, List<Source>>(
  SourcesNotifier.new,
);

class SourcesNotifier extends AsyncNotifier<List<Source>> {
  @override
  Future<List<Source>> build() async =>
      (await ref.watch(vaultProvider.future)).listSources();

  Future<Source> add({
    required String type,
    required String handle,
    String? name,
    String about = '',
  }) async {
    final vault = await ref.read(vaultProvider.future);
    final s = await vault.addSource(
      type: type,
      handle: handle,
      name: name,
      about: about,
    );
    state = AsyncData(await vault.listSources());
    unawaited(ref.read(newsProvider.notifier).refresh(only: s.id));
    return s;
  }

  Future<void> setEnabled(String id, {required bool on}) async {
    final vault = await ref.read(vaultProvider.future);
    await vault.updateSource(id, {'watch': on ? 'daily' : 'off'});
    state = AsyncData(await vault.listSources());
  }

  Future<void> remove(String id) async {
    final vault = await ref.read(vaultProvider.future);
    await vault.deleteSource(id);
    state = AsyncData(await vault.listSources());
  }
}

/// Fetched entries, errors and digests. A cache in app storage: not in
/// `Inbox/`, not synced; anything worth keeping is saved as an item.
class NewsState {
  const NewsState({
    this.entries = const [],
    this.fetchedAt,
    this.errors = const {},
    this.digests = const {},
    this.refreshing = false,
    this.digesting,
  });

  factory NewsState.fromJson(Map<String, Object?> j) => NewsState(
    entries: [
      for (final e in (j['entries'] as List?) ?? const [])
        FeedEntry.fromJson((e as Map).cast<String, Object?>()),
    ],
    fetchedAt: DateTime.tryParse(j['fetchedAt'] as String? ?? ''),
    errors: ((j['errors'] as Map?) ?? const {}).cast<String, String>(),
    digests: {
      for (final d in (j['digests'] as List?) ?? const [])
        if (d is Map)
          DigestPeriod.values.byName(d['period']! as String): Digest.fromJson(
            d.cast<String, Object?>(),
          ),
    },
  );

  /// Newest first.
  final List<FeedEntry> entries;
  final DateTime? fetchedAt;

  /// Last error per source id.
  final Map<String, String> errors;
  final Map<DigestPeriod, Digest> digests;
  final bool refreshing;
  final DigestPeriod? digesting;

  NewsState copyWith({
    List<FeedEntry>? entries,
    DateTime? fetchedAt,
    Map<String, String>? errors,
    Map<DigestPeriod, Digest>? digests,
    bool? refreshing,
    DigestPeriod? digesting,
    bool clearDigesting = false,
  }) => NewsState(
    entries: entries ?? this.entries,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    errors: errors ?? this.errors,
    digests: digests ?? this.digests,
    refreshing: refreshing ?? this.refreshing,
    digesting: clearDigesting ? null : digesting ?? this.digesting,
  );

  Map<String, Object?> toJson() => {
    'entries': [for (final e in entries) e.toJson()],
    if (fetchedAt != null) 'fetchedAt': fetchedAt!.toIso8601String(),
    'errors': errors,
    'digests': [for (final d in digests.values) d.toJson()],
  };

  /// Entries published within [period] of [now].
  List<FeedEntry> within(DigestPeriod period, DateTime now) => [
    for (final e in entries)
      if (e.publishedAt != null &&
          now.difference(e.publishedAt!) <= period.span)
        e,
  ];
}

final newsCacheFileProvider = FutureProvider<File>((ref) async {
  final dir = await getApplicationSupportDirectory();
  return File(p.join(dir.path, 'news_cache.json'));
});

final feedReaderProvider = FutureProvider<FeedReader>(
  (ref) async =>
      HttpFeedReader(limiter: await ref.watch(rateLimiterProvider.future)),
);

final newsProvider = AsyncNotifierProvider<NewsNotifier, NewsState>(
  NewsNotifier.new,
);

class NewsNotifier extends AsyncNotifier<NewsState> {
  /// Entries older than this drop out of the cache.
  static const keep = Duration(days: 35);
  static const maxEntries = 800;

  /// Opening News refreshes when the last fetch is older than this.
  static const staleAfter = Duration(minutes: 30);

  @override
  Future<NewsState> build() async {
    final f = await ref.watch(newsCacheFileProvider.future);
    if (!f.existsSync()) return const NewsState();
    try {
      return NewsState.fromJson(
        (jsonDecode(await f.readAsString()) as Map).cast<String, Object?>(),
      );
    } on Object {
      return const NewsState();
    }
  }

  Future<void> _save(NewsState s) async {
    final f = await ref.read(newsCacheFileProvider.future);
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(s.toJson()));
    await tmp.rename(f.path);
  }

  Future<void> refreshIfStale() async {
    final s = await future;
    final at = s.fetchedAt;
    if (at == null || DateTime.now().toUtc().difference(at) > staleAfter) {
      await refresh();
    }
  }

  /// Reads every enabled source (or only [only]) and merges new entries.
  Future<void> refresh({String? only}) async {
    final current = await future;
    if (current.refreshing) return;
    state = AsyncData(current.copyWith(refreshing: true));
    final sources = [
      for (final s in await ref.read(sourcesProvider.future))
        if (s.enabled &&
            Source.readable.contains(s.type) &&
            (only == null || s.id == only))
          s,
    ];
    final reader = await ref.read(feedReaderProvider.future);
    final now = DateTime.now().toUtc();
    final errors = Map<String, String>.of(current.errors);
    final fresh = <FeedEntry>[];
    await Future.wait([
      for (final s in sources)
        reader
            .read(s)
            .then((list) {
              errors.remove(s.id);
              fresh.addAll(list);
            })
            .catchError((Object e) {
              errors[s.id] = e is ProviderError ? e.message : '$e';
            }),
    ]);
    final base = state.value ?? current;
    final next = base.copyWith(
      entries: merge(base.entries, fresh, now: now),
      fetchedAt: only == null ? now : base.fetchedAt,
      errors: errors,
      refreshing: false,
    );
    state = AsyncData(next);
    await _save(next);
  }

  /// Union by URL; entries without a date get [now]; old ones drop out.
  static List<FeedEntry> merge(
    List<FeedEntry> old,
    List<FeedEntry> fresh, {
    required DateTime now,
  }) {
    final byUrl = <String, FeedEntry>{for (final e in old) e.url: e};
    for (final e in fresh) {
      final prev = byUrl[e.url];
      byUrl[e.url] = FeedEntry(
        sourceId: e.sourceId,
        title: e.title,
        url: e.url,
        summary: e.summary,
        publishedAt: e.publishedAt ?? prev?.publishedAt ?? now,
        author: e.author,
        image: e.image,
      );
    }
    final list =
        byUrl.values
            .where(
              (e) =>
                  e.publishedAt != null &&
                  now.difference(e.publishedAt!) <= keep,
            )
            .toList()
          ..sort((a, b) => b.publishedAt!.compareTo(a.publishedAt!));
    return list.take(maxEntries).toList();
  }

  /// Makes an AI digest of [period]. Throws [ProviderError].
  Future<void> makeDigest(
    DigestPeriod period, {
    required String language,
  }) async {
    final current = await future;
    final entries = current.within(period, DateTime.now().toUtc());
    if (entries.isEmpty) return;
    state = AsyncData(current.copyWith(digesting: period));
    try {
      final names = {
        for (final s in await ref.read(sourcesProvider.future)) s.id: s.name,
      };
      final digest = await Digester(
        await ref.read(llmProvider.future),
      ).run(entries, period, sourceNames: names, language: language);
      final base = state.value ?? current;
      final next = base.copyWith(
        digests: {...base.digests, period: digest},
        clearDigesting: true,
      );
      state = AsyncData(next);
      await _save(next);
    } on Object {
      state = AsyncData(
        (state.value ?? current).copyWith(clearDigesting: true),
      );
      rethrow;
    }
  }
}

/// A search request from another tab (e.g. «Research this» in News).
typedef SearchRequest = ({String mode, String text});

final searchRequestProvider =
    NotifierProvider<SearchRequestNotifier, SearchRequest?>(
      SearchRequestNotifier.new,
    );

class SearchRequestNotifier extends Notifier<SearchRequest?> {
  @override
  SearchRequest? build() => null;

  void send(String mode, String text) => state = (mode: mode, text: text);

  void clear() => state = null;
}
