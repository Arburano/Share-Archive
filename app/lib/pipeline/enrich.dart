import '../providers/llm.dart';
import '../vault/item.dart';

/// Whether an item has enough content for the `enrich` step.
enum EnrichReadiness {
  ready,

  /// Only a link or media without text: waits for fetch / OCR / transcribe.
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

  static EnrichReadiness readiness(ItemEntry entry) {
    final url = entry.item.url;
    var text = entry.text;
    if (url != null) text = text.replaceAll(url, '');
    final own = text.trim().length + (entry.item.userNote?.trim().length ?? 0);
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
    final files = item.media.map((m) => m.name).toList();
    if (files.isNotEmpty) b.writeln('Files: ${files.join(', ')}');
    if (item.userNote != null) b.writeln('User note: ${item.userNote}');
    var text = entry.text.trim();
    if (text.length > maxChars) {
      text = '${text.substring(0, maxChars)}\n[…truncated]';
    }
    b
      ..writeln('Content:')
      ..writeln('"""')
      ..writeln(text)
      ..writeln('"""');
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
