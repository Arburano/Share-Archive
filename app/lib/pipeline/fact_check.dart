import '../providers/llm.dart';
import '../providers/web/web_search.dart';
import 'evidence.dart';

enum Verdict { supported, contradicted, mixed, unverified }

/// Whether a verdict rests on found sources or only on the model's memory.
enum VerdictBasis { sources, modelKnowledge }

class ClaimCheck {
  const ClaimCheck({
    required this.claim,
    required this.verdict,
    required this.explanation,
    required this.basis,
    this.sources = const [],
  });

  factory ClaimCheck.fromJson(Map<String, Object?> j) => ClaimCheck(
    claim: j['claim']! as String,
    verdict: Verdict.values.asNameMap()[j['verdict']] ?? Verdict.unverified,
    explanation: j['explanation'] as String? ?? '',
    basis: j['basis'] == 'modelKnowledge'
        ? VerdictBasis.modelKnowledge
        : VerdictBasis.sources,
    sources: [for (final s in (j['sources'] as List?) ?? const []) s as int],
  );

  final String claim;
  final Verdict verdict;
  final String explanation;
  final VerdictBasis basis;

  /// 1-based indices into [FactCheckReport.sources].
  final List<int> sources;

  Map<String, Object?> toJson() => {
    'claim': claim,
    'verdict': verdict.name,
    'explanation': explanation,
    'basis': basis.name,
    'sources': sources,
  };
}

/// Result of a fact check; stored as `factcheck.json` next to `item.json`
/// (docs/data-model.md).
class FactCheckReport {
  const FactCheckReport({
    required this.checkedAt,
    required this.model,
    required this.summary,
    required this.claims,
    required this.sources,
  });

  factory FactCheckReport.fromJson(Map<String, Object?> j) => FactCheckReport(
    checkedAt: DateTime.parse(j['checkedAt']! as String),
    model: j['model'] as String? ?? '',
    summary: j['summary'] as String? ?? '',
    claims: [
      for (final c in (j['claims'] as List?) ?? const [])
        ClaimCheck.fromJson((c as Map).cast<String, Object?>()),
    ],
    sources: [
      for (final s in (j['sources'] as List?) ?? const [])
        WebResult.fromJson((s as Map).cast<String, Object?>()),
    ],
  );

  final DateTime checkedAt;
  final String model;
  final String summary;
  final List<ClaimCheck> claims;
  final List<WebResult> sources;

  Map<String, Object?> toJson() => {
    'schemaVersion': 1,
    'checkedAt': checkedAt.toUtc().toIso8601String(),
    'model': model,
    'summary': summary,
    'claims': [for (final c in claims) c.toJson()],
    'sources': [for (final s in sources) s.toJson()],
  };
}

enum FactCheckStage { claims, searching, judging }

/// Extracts checkable claims, finds evidence in free sources (Wikipedia
/// first) and rates each claim. Gemini on the free tier has no Google
/// Search, so verdicts without sources are marked `modelKnowledge`.
class FactChecker {
  const FactChecker({required this.llm, required this.searches, this.clock});

  final Llm llm;
  final List<WebSearch> searches;
  final DateTime Function()? clock;

  static const maxClaims = 5;

  static const _claimsSystem = '''
Extract up to 5 specific, checkable factual claims from the text: numbers,
dates, names, events, technical statements. Skip opinions, advice and
obvious statements. If the text is itself one claim, return it. Keep each
claim self-contained and in the text's language. For each, write a short
keyword query to look it up on Wikipedia and the ISO 639-1 language to
search in (the claim's language for local topics, "en" otherwise).''';

  static const _claimsSchema = <String, Object?>{
    'type': 'OBJECT',
    'properties': {
      'claims': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'claim': {'type': 'STRING'},
            'query': {'type': 'STRING'},
            'language': {'type': 'STRING'},
          },
          'required': ['claim', 'query', 'language'],
        },
      },
    },
    'required': ['claims'],
  };

  static const _judgeSystem = '''
You are a careful fact checker. For each numbered claim decide:
- supported: the numbered sources confirm it;
- contradicted: the sources say otherwise;
- mixed: partly right, or sources disagree;
- unverified: the sources do not cover it.
Base verdicts on the sources and cite their numbers. If no source covers a
claim but you are confident from general knowledge, you may give a verdict
with basis "modelKnowledge" and say so; otherwise use "unverified".
explanation: one or two sentences, in the claims' language.
summary: one sentence on the text as a whole.''';

  static const _judgeSchema = <String, Object?>{
    'type': 'OBJECT',
    'properties': {
      'summary': {'type': 'STRING'},
      'verdicts': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'claim': {'type': 'INTEGER'},
            'verdict': {
              'type': 'STRING',
              'enum': ['supported', 'contradicted', 'mixed', 'unverified'],
            },
            'basis': {
              'type': 'STRING',
              'enum': ['sources', 'modelKnowledge'],
            },
            'explanation': {'type': 'STRING'},
            'sources': {
              'type': 'ARRAY',
              'items': {'type': 'INTEGER'},
            },
          },
          'required': ['claim', 'verdict', 'basis', 'explanation', 'sources'],
        },
      },
    },
    'required': ['summary', 'verdicts'],
  };

  /// Checks [text] (an item's content or a claim typed by the user).
  Future<FactCheckReport> check(
    String text, {
    void Function(FactCheckStage)? onStage,
  }) async {
    onStage?.call(FactCheckStage.claims);
    final clipped = text.length > 12000 ? text.substring(0, 12000) : text;
    final extracted = await llm.generateJson(
      system: _claimsSystem,
      prompt: 'Text:\n"""\n$clipped\n"""',
      schema: _claimsSchema,
    );
    final raw = [
      for (final c in (extracted['claims'] as List?) ?? const <Object?>[])
        if (c is Map && (c['claim'] as String? ?? '').trim().isNotEmpty)
          c.cast<String, Object?>(),
    ].take(maxClaims).toList();
    final now = (clock ?? DateTime.now)().toUtc();
    if (raw.isEmpty) {
      return FactCheckReport(
        checkedAt: now,
        model: llm.model,
        summary: '',
        claims: const [],
        sources: const [],
      );
    }

    onStage?.call(FactCheckStage.searching);
    final sources = await gatherEvidence(
      searches,
      queriesIn(raw, max: maxClaims),
      perQuery: 2,
      max: 15,
    );

    onStage?.call(FactCheckStage.judging);
    final claimsText = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      claimsText.writeln('${i + 1}. ${raw[i]['claim']}');
    }
    final judged = await llm.generateJson(
      system: _judgeSystem,
      prompt:
          'Claims:\n$claimsText\nSources:\n'
          '${sources.isEmpty ? '(none found)\n' : sourcesBlock(sources)}',
      schema: _judgeSchema,
    );
    final byClaim = <int, Map<String, Object?>>{
      for (final v in (judged['verdicts'] as List?) ?? const <Object?>[])
        if (v is Map && v['claim'] is num)
          (v['claim']! as num).toInt(): v.cast<String, Object?>(),
    };
    return FactCheckReport(
      checkedAt: now,
      model: llm.model,
      summary: (judged['summary'] as String? ?? '').trim(),
      claims: [
        for (var i = 0; i < raw.length; i++)
          () {
            final v = byClaim[i + 1] ?? const <String, Object?>{};
            final refs = refsIn(v['sources'], sources.length);
            final basis = v['basis'] == 'modelKnowledge' || refs.isEmpty
                ? VerdictBasis.modelKnowledge
                : VerdictBasis.sources;
            final verdict =
                Verdict.values.asNameMap()[v['verdict']] ?? Verdict.unverified;
            return ClaimCheck(
              claim: (raw[i]['claim']! as String).trim(),
              verdict: verdict,
              explanation: (v['explanation'] as String? ?? '').trim(),
              basis: verdict == Verdict.unverified
                  ? VerdictBasis.sources
                  : basis,
              sources: refs,
            );
          }(),
      ],
      sources: sources,
    );
  }
}
