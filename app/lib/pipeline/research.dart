import '../providers/llm.dart';
import '../providers/web/web_search.dart';
import '../vault/item.dart';
import 'evidence.dart';

/// One new piece of information with its sources.
class Finding {
  const Finding(this.text, {this.sources = const [], this.archive = const []});

  final String text;

  /// 1-based indices into [ResearchResult.sources].
  final List<int> sources;

  /// 1-based indices into [ResearchResult.archive].
  final List<int> archive;
}

class ResearchResult {
  const ResearchResult({
    required this.question,
    required this.known,
    required this.findings,
    required this.gaps,
    required this.sources,
    required this.archive,
  });

  final String question;

  /// What the archive already says.
  final String known;
  final List<Finding> findings;

  /// What is still unanswered.
  final List<String> gaps;
  final List<WebResult> sources;
  final List<ItemEntry> archive;
}

/// What the research is doing, for the progress line.
enum ResearchStage { planning, searching, writing }

/// «Дошук»: finds what the archive is missing about a question in free
/// public sources and says what is new (docs/discovery.md). Nothing is
/// saved; the user saves sources they want.
class Researcher {
  const Researcher({required this.llm, required this.searches});

  final Llm llm;
  final List<WebSearch> searches;

  static const _planSystem = '''
You help extend a personal archive. Given a question and short notes on what
the archive already holds, list what is missing and write up to 3 search
queries for Wikipedia, Hacker News and Reddit that would fill the gaps.
Queries are short keyword phrases. For each query give the ISO 639-1
language to search Wikipedia in: the question's language for local topics,
"en" otherwise.''';

  static const _planSchema = <String, Object?>{
    'type': 'OBJECT',
    'properties': {
      'gaps': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'queries': {'type': 'ARRAY', 'items': queryItemSchema},
    },
    'required': ['gaps', 'queries'],
  };

  static const _writeSystem = '''
You extend a personal archive with new information. Use only the numbered
search results; never add facts that are not in them.
- known: 1-3 sentences on what the archive already covers ("" if nothing).
- findings: up to 6 points that are NEW compared to the archive, each with
  the numbers of the results that support it in "sources" and, if it
  extends an archive item, its number in "archive".
- gaps: what is still unanswered.
Answer in the language of the question. Be concise and specific.''';

  static const _writeSchema = <String, Object?>{
    'type': 'OBJECT',
    'properties': {
      'known': {'type': 'STRING'},
      'findings': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'text': {'type': 'STRING'},
            'sources': {
              'type': 'ARRAY',
              'items': {'type': 'INTEGER'},
            },
            'archive': {
              'type': 'ARRAY',
              'items': {'type': 'INTEGER'},
            },
          },
          'required': ['text', 'sources'],
        },
      },
      'gaps': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
    },
    'required': ['known', 'findings', 'gaps'],
  };

  /// [archive] are the best local matches; items of private topics must be
  /// left out by the caller.
  Future<ResearchResult> run(
    String question,
    List<ItemEntry> archive, {
    void Function(ResearchStage)? onStage,
  }) async {
    onStage?.call(ResearchStage.planning);
    final notes = archiveBlock(archive);
    final plan = await llm.generateJson(
      system: _planSystem,
      prompt: 'Question: $question\n\nArchive:\n$notes',
      schema: _planSchema,
    );
    var queries = queriesIn(plan['queries']);
    if (queries.isEmpty) queries = [(query: question, language: 'en')];

    onStage?.call(ResearchStage.searching);
    final sources = await gatherEvidence(searches, queries);

    onStage?.call(ResearchStage.writing);
    if (sources.isEmpty) {
      return ResearchResult(
        question: question,
        known: '',
        findings: const [],
        gaps: _strings(plan['gaps']),
        sources: const [],
        archive: archive,
      );
    }
    final out = await llm.generateJson(
      system: _writeSystem,
      prompt:
          'Question: $question\n\nArchive:\n$notes\n'
          'Search results:\n${sourcesBlock(sources)}',
      schema: _writeSchema,
    );
    return ResearchResult(
      question: question,
      known: (out['known'] as String? ?? '').trim(),
      findings: [
        for (final f in (out['findings'] as List?) ?? const <Object?>[])
          if (f is Map && (f['text'] as String? ?? '').trim().isNotEmpty)
            Finding(
              (f['text']! as String).trim(),
              sources: refsIn(f['sources'], sources.length),
              archive: refsIn(f['archive'], archive.length),
            ),
      ],
      gaps: _strings(out['gaps']),
      sources: sources,
      archive: archive,
    );
  }

  /// `[A1] Title — summary` lines for the prompt.
  static String archiveBlock(List<ItemEntry> archive) {
    if (archive.isEmpty) return '(nothing yet)\n';
    final b = StringBuffer();
    for (var i = 0; i < archive.length; i++) {
      final e = archive[i];
      final about = e.item.aiSummary ?? e.preview;
      final short = about.length > 500 ? '${about.substring(0, 500)}…' : about;
      b.writeln('[A${i + 1}] ${e.title ?? ''} — $short');
    }
    return b.toString();
  }

  static List<String> _strings(Object? v) => [
    for (final e in (v is List ? v : const <Object?>[]))
      if (e is String && e.trim().isNotEmpty) e.trim(),
  ];
}
