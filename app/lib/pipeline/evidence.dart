import '../providers/llm.dart';
import '../providers/web/web_search.dart';

/// A search to run: text and the language to search Wikipedia in.
typedef SearchQuery = ({String query, String language});

/// Runs [queries] on every provider, dedupes by URL, keeps order of
/// relevance per query. A provider that fails is skipped; if all of them
/// fail for lack of network, throws [NetworkError].
Future<List<WebResult>> gatherEvidence(
  List<WebSearch> searches,
  List<SearchQuery> queries, {
  int perQuery = 3,
  int max = 18,
}) async {
  // Each call resolves to its results or to the error, so none goes unheard.
  final outcomes = await Future.wait([
    for (final q in queries)
      for (final s in searches)
        s
            .search(q.query, limit: perQuery, language: q.language)
            .then<Object>((r) => r)
            .catchError((Object e) => e, test: (e) => e is ProviderError),
  ]);
  final results = outcomes.whereType<List<WebResult>>().toList();
  if (outcomes.isNotEmpty && outcomes.every((o) => o is NetworkError)) {
    throw const NetworkError('No connection to search sources');
  }
  final seen = <String>{};
  final out = <WebResult>[];
  // Round-robin so each query and source contributes its best hits first.
  for (var i = 0; out.length < max; i++) {
    var any = false;
    for (final list in results) {
      if (i < list.length) {
        any = true;
        final r = list[i];
        if (r.title.trim().isNotEmpty && seen.add(r.url)) out.add(r);
        if (out.length >= max) break;
      }
    }
    if (!any) break;
  }
  return out;
}

/// Numbered list of sources for a prompt: `[1] Title (source)\nsnippet`.
String sourcesBlock(List<WebResult> sources) {
  final b = StringBuffer();
  for (var i = 0; i < sources.length; i++) {
    final s = sources[i];
    b.writeln('[${i + 1}] ${s.title} (${s.source}, ${s.url})');
    if (s.snippet.isNotEmpty) b.writeln(s.snippet);
    b.writeln();
  }
  return b.toString();
}

/// Valid 1-based references into a list of [length].
List<int> refsIn(Object? v, int length) => [
  for (final e in (v is List ? v : const <Object?>[]))
    if (e is num && e >= 1 && e <= length) e.toInt(),
];

List<SearchQuery> queriesIn(Object? v, {int max = 3}) => [
  for (final e in (v is List ? v : const <Object?>[]))
    if (e is Map && e['query'] is String && (e['query'] as String).isNotEmpty)
      (
        query: e['query']! as String,
        language: (e['language'] as String? ?? 'en').toLowerCase(),
      ),
].take(max).toList();

const queryItemSchema = <String, Object?>{
  'type': 'OBJECT',
  'properties': {
    'query': {'type': 'STRING'},
    'language': {'type': 'STRING'},
  },
  'required': ['query', 'language'],
};
