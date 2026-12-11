/// In-memory search over loaded items. Stand-in until the FTS5 + vector
/// index lands (M0-08, M1-09, M4); same inputs and outputs.
library;

import '../../vault/item.dart';

/// Lowercased words of 2+ letters, Latin or Cyrillic.
List<String> tokenize(String s) => RegExp(
  r"[\p{L}\p{N}']{2,}",
  unicode: true,
).allMatches(s.toLowerCase()).map((m) => m.group(0)!).toList();

String _haystack(ItemEntry e) => [
  e.title ?? '',
  e.fullText,
  e.item.userNote ?? '',
  e.item.url ?? '',
  e.item.aiSummary ?? '',
  e.item.tags.join(' '),
  e.item.keyPoints.join(' '),
  for (final m in e.item.media) m.name,
].join('\n').toLowerCase();

/// Items containing every word of [query]; newest first.
List<ItemEntry> findItems(List<ItemEntry> entries, String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return const [];
  return [
    for (final e in entries)
      if (words.every(_haystack(e).contains)) e,
  ];
}

/// A paragraph of a saved item that matches a question.
class Passage {
  const Passage(this.entry, this.text, this.score);

  final ItemEntry entry;
  final String text;
  final double score;
}

const _stop = {
  // en
  'the', 'and', 'for', 'are', 'was', 'what', 'how', 'why', 'who', 'which',
  'with', 'that', 'this', 'from', 'about', 'did', 'does', 'have', 'has',
  'you', 'your', 'can', 'could', 'should', 'there', 'their', 'when', 'where',
  'into', 'any', 'all', 'some', 'saved', 'save', 'me', 'my', 'is', 'in',
  'of', 'to', 'on', 'it', 'be', 'do', 'or', 'an', 'as', 'at', 'by',
  // uk
  'що', 'як', 'чому', 'хто', 'який', 'яка', 'які', 'яке', 'де', 'коли', 'це',
  'та', 'і', 'й', 'на', 'до', 'по', 'за', 'про', 'від', 'для', 'не', 'чи',
  'або', 'але', 'мені', 'мої', 'мій', 'моя', 'є', 'було', 'був', 'була', 'ми',
  'ви', 'він', 'вона', 'вони', 'ще', 'вже', 'так', 'там', 'тут', 'із', 'зі',
};

/// Best-matching paragraphs for a natural-language [question]:
/// word overlap weighted by rarity (a light BM25), one passage per item.
List<Passage> passagesFor(
  List<ItemEntry> entries,
  String question, {
  int limit = 6,
}) {
  final terms = tokenize(question).where((t) => !_stop.contains(t)).toSet();
  if (terms.isEmpty) return const [];

  // Document frequency per term, for rarity weighting.
  final docs = [for (final e in entries) _haystack(e)];
  final idf = <String, double>{};
  for (final t in terms) {
    final df = docs.where((d) => d.contains(t)).length;
    idf[t] = df == 0 ? 0 : 1 + (entries.length / df);
  }

  final out = <Passage>[];
  for (final e in entries) {
    final paragraphs = [
      if (e.title != null) e.title!,
      ...e.fullText.split(RegExp(r'\n\s*\n')),
      if (e.item.userNote != null) e.item.userNote!,
    ].map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    Passage? best;
    for (final (i, para) in paragraphs.indexed) {
      final lower = para.toLowerCase();
      var score = 0.0;
      for (final t in terms) {
        if (lower.contains(t)) score += idf[t]!;
      }
      if (score == 0) continue;
      // Prefer focused paragraphs over very long ones.
      score /= 1 + para.length / 1200;
      if (best == null || score > best.score) {
        // A short match (a heading, a question) reads better with what
        // follows it.
        final text = para.length < 160 && i + 1 < paragraphs.length
            ? '$para\n${paragraphs[i + 1]}'
            : para;
        best = Passage(e, _clip(text, 420), score);
      }
    }
    if (best != null) out.add(best);
  }
  out.sort((a, b) => b.score.compareTo(a.score));
  return out.take(limit).toList();
}

String _clip(String s, int max) =>
    s.length <= max ? s : '${s.substring(0, max).trimRight()}…';
