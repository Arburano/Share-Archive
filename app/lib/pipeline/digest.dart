import '../providers/feeds/feed_reader.dart';
import '../providers/llm.dart';
import 'evidence.dart';

/// Time windows of News, as in ClawFeed: 4 hours, a day, a week, a month.
enum DigestPeriod {
  hours4(Duration(hours: 4)),
  day(Duration(days: 1)),
  week(Duration(days: 7)),
  month(Duration(days: 30));

  const DigestPeriod(this.span);

  final Duration span;
}

class DigestPoint {
  const DigestPoint(this.text, this.refs);

  factory DigestPoint.fromJson(Map<String, Object?> j) => DigestPoint(
    j['text']! as String,
    [for (final r in (j['refs'] as List?) ?? const []) r as int],
  );

  final String text;

  /// 1-based indices into [Digest.entryUrls].
  final List<int> refs;

  Map<String, Object?> toJson() => {'text': text, 'refs': refs};
}

class DigestSection {
  const DigestSection(this.title, this.points);

  factory DigestSection.fromJson(Map<String, Object?> j) =>
      DigestSection(j['title']! as String, [
        for (final p in (j['points'] as List?) ?? const [])
          DigestPoint.fromJson((p as Map).cast<String, Object?>()),
      ]);

  final String title;
  final List<DigestPoint> points;

  Map<String, Object?> toJson() => {
    'title': title,
    'points': [for (final p in points) p.toJson()],
  };
}

/// An AI summary of the news in one period; kept in the News cache.
class Digest {
  const Digest({
    required this.period,
    required this.generatedAt,
    required this.headline,
    required this.sections,
    required this.entryUrls,
  });

  factory Digest.fromJson(Map<String, Object?> j) => Digest(
    period: DigestPeriod.values.byName(j['period']! as String),
    generatedAt: DateTime.parse(j['generatedAt']! as String),
    headline: j['headline'] as String? ?? '',
    sections: [
      for (final s in (j['sections'] as List?) ?? const [])
        DigestSection.fromJson((s as Map).cast<String, Object?>()),
    ],
    entryUrls: [for (final u in (j['entryUrls'] as List?) ?? const []) '$u'],
  );

  final DigestPeriod period;
  final DateTime generatedAt;
  final String headline;
  final List<DigestSection> sections;

  /// URLs of the entries the model saw, in prompt order.
  final List<String> entryUrls;

  Map<String, Object?> toJson() => {
    'period': period.name,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
    'headline': headline,
    'sections': [for (final s in sections) s.toJson()],
    'entryUrls': entryUrls,
  };
}

/// Groups recent entries into themes and drops noise, in one request.
class Digester {
  const Digester(this.llm);

  final Llm llm;

  /// Most entries sent to the model in one digest.
  static const maxEntries = 80;

  static const _system = '''
You write a news digest for one reader. From the numbered entries:
- group what matters into 2-6 themed sections;
- each point is one or two sentences of substance (what happened and why
  it matters), not a restated headline; merge duplicates from different
  sources into one point and cite all their numbers in refs;
- drop noise: ads, giveaways, low-value chatter, repeats;
- headline: one sentence on the most important thing in this period.
Write in the requested language.''';

  static const _schema = <String, Object?>{
    'type': 'OBJECT',
    'properties': {
      'headline': {'type': 'STRING'},
      'sections': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'title': {'type': 'STRING'},
            'points': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'text': {'type': 'STRING'},
                  'refs': {
                    'type': 'ARRAY',
                    'items': {'type': 'INTEGER'},
                  },
                },
                'required': ['text', 'refs'],
              },
            },
          },
          'required': ['title', 'points'],
        },
      },
    },
    'required': ['headline', 'sections'],
  };

  /// [entries] newest first; [sourceNames] maps source id to its name.
  Future<Digest> run(
    List<FeedEntry> entries,
    DigestPeriod period, {
    required Map<String, String> sourceNames,
    required String language,
    DateTime Function()? clock,
  }) async {
    final used = entries.take(maxEntries).toList();
    final b = StringBuffer();
    for (var i = 0; i < used.length; i++) {
      final e = used[i];
      b.writeln('[${i + 1}] ${e.title} (${sourceNames[e.sourceId] ?? ''})');
      if (e.summary.isNotEmpty) {
        b.writeln(
          e.summary.length > 300
              ? '${e.summary.substring(0, 300)}…'
              : e.summary,
        );
      }
    }
    final out = await llm.generateJson(
      system: _system,
      prompt: 'Language: $language\nPeriod: ${period.name}\n\nEntries:\n$b',
      schema: _schema,
    );
    return Digest(
      period: period,
      generatedAt: (clock ?? DateTime.now)().toUtc(),
      headline: (out['headline'] as String? ?? '').trim(),
      sections: [
        for (final s in (out['sections'] as List?) ?? const <Object?>[])
          if (s is Map && s['title'] is String)
            DigestSection((s['title']! as String).trim(), [
              for (final p in (s['points'] as List?) ?? const <Object?>[])
                if (p is Map && (p['text'] as String? ?? '').trim().isNotEmpty)
                  DigestPoint(
                    (p['text']! as String).trim(),
                    refsIn(p['refs'], used.length),
                  ),
            ]),
      ].where((s) => s.points.isNotEmpty).toList(),
      entryUrls: [for (final e in used) e.url],
    );
  }
}
