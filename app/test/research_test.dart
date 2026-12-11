import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/pipeline/fact_check.dart';
import 'package:share_archive/pipeline/research.dart';
import 'package:share_archive/providers/llm.dart';
import 'package:share_archive/providers/web/web_search.dart';
import 'package:share_archive/vault/item.dart';

class _Llm implements Llm {
  _Llm(this.answers);

  /// Answers in call order.
  final List<Map<String, Object?>> answers;
  final prompts = <String>[];

  @override
  String get model => 'fake';

  @override
  Future<Map<String, Object?>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
  }) async {
    prompts.add(prompt);
    return answers[prompts.length - 1];
  }
}

class _Search implements WebSearch {
  final queries = <String>[];

  @override
  String get id => 'wikipedia';

  @override
  Future<List<WebResult>> search(
    String query, {
    int limit = 5,
    String language = 'en',
  }) async {
    queries.add('$language:$query');
    return [
      WebResult(
        title: 'About $query',
        url: 'https://w/$query',
        source: id,
        snippet: 'Facts on $query',
      ),
    ];
  }
}

ItemEntry _entry(String id, String text) => ItemEntry(
  Item({
    'id': id,
    'createdAt': '2026-12-06T10:00:00Z',
    'kind': 'text',
    'ai': {'title': 'Title $id', 'summary': 'Summary $id'},
  }, dirPath: '/tmp/$id'),
  text,
);

void main() {
  test('research plans queries, searches and cites sources', () async {
    final llm = _Llm([
      {
        'gaps': ['rules'],
        'queries': [
          {'query': 'blind auction', 'language': 'EN'},
          {'query': 'аукціон', 'language': 'uk'},
        ],
      },
      {
        'known': 'You have one idea.',
        'findings': [
          {
            'text': 'Bids are sealed.',
            'sources': [1, 9],
            'archive': [1],
          },
          {'text': '  ', 'sources': <int>[]},
        ],
        'gaps': ['prize sizes'],
      },
    ]);
    final search = _Search();
    final stages = <ResearchStage>[];
    final r = await Researcher(llm: llm, searches: [search]).run(
      'How do blind auctions work?',
      [_entry('a', 'Idea text')],
      onStage: stages.add,
    );
    expect(search.queries, ['en:blind auction', 'uk:аукціон']);
    expect(llm.prompts.first, contains('[A1] Title a — Summary a'));
    expect(llm.prompts.last, contains('[1] About blind auction'));
    expect(r.findings.single.text, 'Bids are sealed.');
    expect(r.findings.single.sources, [1]);
    expect(r.findings.single.archive, [1]);
    expect(r.gaps, ['prize sizes']);
    expect(stages, ResearchStage.values);
  });

  test('fact check rates claims and keeps the report as JSON', () async {
    final llm = _Llm([
      {
        'claims': [
          {
            'claim': 'Storage Wars airs on A&E.',
            'query': 'Storage Wars',
            'language': 'en',
          },
          {
            'claim': 'It started in 1990.',
            'query': 'Storage Wars 1990',
            'language': 'en',
          },
          {
            'claim': 'It is popular.',
            'query': 'Storage Wars',
            'language': 'en',
          },
        ],
      },
      {
        'summary': 'Mostly right.',
        'verdicts': [
          {
            'claim': 1,
            'verdict': 'supported',
            'basis': 'sources',
            'explanation': 'Wikipedia says so.',
            'sources': [1],
          },
          {
            'claim': 2,
            'verdict': 'contradicted',
            'basis': 'sources',
            'explanation': 'It began in 2010.',
            'sources': <int>[],
          },
        ],
      },
    ]);
    final report = await FactChecker(
      llm: llm,
      searches: [_Search()],
      clock: () => DateTime.utc(2026, 12, 6),
    ).check('Storage Wars airs on A&E since 1990.');

    expect(report.claims, hasLength(3));
    expect(report.claims[0].verdict, Verdict.supported);
    expect(report.claims[0].basis, VerdictBasis.sources);
    // A verdict without cited sources is marked as the model's knowledge.
    expect(report.claims[1].basis, VerdictBasis.modelKnowledge);
    // A claim the model skipped stays unverified.
    expect(report.claims[2].verdict, Verdict.unverified);
    // Same query twice is searched twice but the source appears once.
    expect(report.sources.map((s) => s.url), [
      'https://w/Storage Wars',
      'https://w/Storage Wars 1990',
    ]);

    final back = FactCheckReport.fromJson(report.toJson());
    expect(back.claims[1].explanation, 'It began in 2010.');
    expect(back.sources.first.title, 'About Storage Wars');
    expect(back.checkedAt, DateTime.utc(2026, 12, 6));
  });

  test('text without claims needs one model call', () async {
    final llm = _Llm([
      {'claims': <Object?>[]},
    ]);
    final report = await FactChecker(
      llm: llm,
      searches: [_Search()],
    ).check('I like it.');
    expect(report.claims, isEmpty);
    expect(llm.prompts, hasLength(1));
  });
}
