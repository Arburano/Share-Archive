import '../providers/llm.dart';
import '../vault/item.dart';

/// Whether an item has enough content for the `enrich` step.
enum EnrichReadiness {
  ready,

  /// The page or video is still downloading.
  waitingForDownload,

  /// Speech is still being turned into text.
  waitingForTranscript,

  /// Only a link or media without text, and nothing more is coming yet.
  needsContent,
}

/// `enrich` step: title, summary, key points, tags, type and language in one
/// structured-output request (docs/ingestion.md).
class EnrichStep {
  const EnrichStep(this.llm);

  final Llm llm;

  /// Characters of own text needed to describe an item without fetching.
  static const minChars = 40;

  /// Text sent to the model is capped to keep within free-tier token budgets.
  static const maxChars = 24000;

  static const contentTypes = [
    'idea',
    'tutorial',
    'news',
    'reference',
    'prompt',
    'tool',
    'thought',
    'discussion',
  ];

  static const _busy = {'pending', 'running', 'waiting_quota'};

  static EnrichReadiness readiness(ItemEntry entry) {
    final item = entry.item;
    final url = item.url;
    if (url != null && _busy.contains(item.status['fetch'] ?? 'pending')) {
      return EnrichReadiness.waitingForDownload;
    }
    if (_busy.contains(item.status['transcribe'] ?? 'skipped')) {
      return EnrichReadiness.waitingForTranscript;
    }
    var text = entry.text;
    if (url != null) text = text.replaceAll(url, '');
    final own =
        text.trim().length +
        (item.userNote?.trim().length ?? 0) +
        entry.fetched.trim().length +
        entry.transcript.trim().length;
    return own >= minChars
        ? EnrichReadiness.ready
        : EnrichReadiness.needsContent;
  }

  static const system = '''
You index a personal archive of saved content: AI chat answers, articles,
social posts, notes and files. Describe the item so it can be found later.
- Write title, summary, keyPoints and tags in the language of the content
  (Ukrainian stays Ukrainian, English stays English).
- title: specific, at most 90 characters, no quotes, no trailing period.
- summary: 2-4 sentences on what it is and why it may matter.
- keyPoints: up to 5 short facts, ideas or steps; empty for short items.
- tags: 3-7 lowercase topic words or short phrases, no '#'.
- contentType: one of idea, tutorial, news, reference, prompt, tool,
  thought, discussion.
- language: ISO 639-1 code of the content.
The user's note, if present, explains why they saved it; use it as context
but describe the content itself. Never invent facts that are not in it.''';

  static const schema = <String, Object?>{
    'type': 'OBJECT',
    'properties': {
      'title': {'type': 'STRING'},
      'summary': {'type': 'STRING'},
      'keyPoints': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'tags': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'contentType': {'type': 'STRING', 'enum': contentTypes},
      'language': {'type': 'STRING'},
    },
    'required': ['title', 'summary', 'tags', 'contentType', 'language'],
    'propertyOrdering': [
      'title',
      'summary',
      'keyPoints',
      'tags',
      'contentType',
      'language',
    ],
  };

  static String prompt(ItemEntry entry) {
    final item = entry.item;
    final b = StringBuffer()..writeln('Kind: ${item.kind}');
    if (item.url != null) b.writeln('URL: ${item.url}');
    if (item.author != null) b.writeln('Author: ${item.author}');
    final files = item.media
        .where((m) => !m.fetched)
        .map((m) => m.name)
        .toList();
    if (files.isNotEmpty) b.writeln('Files: ${files.join(', ')}');
    if (item.userNote != null) b.writeln('User note: ${item.userNote}');

    var budget = maxChars;
    void section(String label, String text) {
      var t = text.trim();
      if (t.isEmpty || budget <= 0) return;
      if (t.length > budget) t = '${t.substring(0, budget)}\n[…truncated]';
      budget -= t.length;
      b
        ..writeln('$label:')
        ..writeln('"""')
        ..writeln(t)
        ..writeln('"""');
    }

    final own = item.url != null && entry.text.trim() == item.url
        ? ''
        : entry.text;
    section('Content', own);
    section('Downloaded page or video description', entry.fetched);
    section('Transcript of the video or audio', entry.transcript);
    return b.toString();
  }

  /// Runs the model and returns the new `ai` object, keeping fields of
  /// [ItemEntry.item] that this step does not produce.
  ///
  /// Throws [ProviderError].
  Future<Map<String, Object?>> run(ItemEntry entry) async {
    final out = await llm.generateJson(
      system: system,
      prompt: prompt(entry),
      schema: schema,
    );
    return {
      ...?(entry.item.json['ai'] as Map?)?.cast<String, Object?>(),
      ...clean(out),
    };
  }

  /// Validates model output against the `ai` part of item.schema.json.
  static Map<String, Object?> clean(Map<String, Object?> out) {
    String? str(Object? v, int max) {
      if (v is! String) return null;
      final t = v.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (t.isEmpty) return null;
      return t.length <= max ? t : '${t.substring(0, max - 1).trimRight()}…';
    }

    List<String> list(Object? v, int maxItems, int maxLen) => [
      for (final e in (v is List ? v : const <Object?>[])) ?str(e, maxLen),
    ].take(maxItems).toList();

    final title = str(out['title'], 120);
    final summary = str(out['summary'], 1200);
    if (title == null || summary == null) {
      throw const BadResponse('Model returned no title or summary');
    }
    final tags = {
      for (final t in list(out['tags'], 10, 40))
        t.toLowerCase().replaceFirst(RegExp('^#'), ''),
    }.where((t) => t.isNotEmpty).toList();
    final type = out['contentType'];
    final lang = str(out['language'], 8)?.toLowerCase();
    return {
      'title': title,
      'summary': summary,
      'keyPoints': list(out['keyPoints'], 5, 300),
      'tags': tags,
      if (contentTypes.contains(type)) 'contentType': type,
      if (lang != null && RegExp(r'^[a-z]{2,3}$').hasMatch(lang))
        'language': lang,
    };
  }
}
