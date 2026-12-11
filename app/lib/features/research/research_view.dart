import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../pipeline/research.dart';
import '../../vault/item.dart';
import '../common/kind_icon.dart';
import '../common/l10n.dart';
import '../common/pipeline.dart';
import '../search/local_search.dart';
import 'ai_error.dart';
import 'source_tile.dart';

/// Runs Research for [question] and shows what is new.
class ResearchView extends ConsumerStatefulWidget {
  const ResearchView({
    required this.question,
    required this.entries,
    super.key,
  });

  final String question;
  final List<ItemEntry> entries;

  @override
  ConsumerState<ResearchView> createState() => _ResearchViewState();
}

class _ResearchViewState extends ConsumerState<ResearchView> {
  ResearchStage _stage = ResearchStage.planning;
  ResearchResult? _result;
  Object? _error;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(ResearchView old) {
    super.didUpdateWidget(old);
    if (old.question != widget.question) _start();
  }

  Future<void> _start() async {
    final run = ++_run;
    setState(() {
      _stage = ResearchStage.planning;
      _result = null;
      _error = null;
    });
    final private = ref.read(privateTopicIdsProvider);
    final archive = [
      for (final p in passagesFor(widget.entries, widget.question, limit: 8))
        if (!p.entry.item.projectIds.any(private.contains)) p.entry,
    ].take(5).toList();
    try {
      final researcher = await ref.read(researcherProvider.future);
      final result = await researcher.run(
        widget.question,
        archive,
        onStage: (s) {
          if (mounted && run == _run) setState(() => _stage = s);
        },
      );
      if (mounted && run == _run) setState(() => _result = result);
    } on Object catch (e) {
      if (mounted && run == _run) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(AppSpace.gutter),
        children: [
          Text(aiErrorText(context, _error!), style: AppType.body),
          const SizedBox(height: AppSpace.m),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(onPressed: _start, child: Text(l10n.retry)),
          ),
        ],
      );
    }
    final r = _result;
    if (r == null) {
      return Align(
        alignment: Alignment.topLeft,
        child: StageLine(switch (_stage) {
          ResearchStage.planning => l10n.stagePlanning,
          ResearchStage.searching => l10n.stageSearching,
          ResearchStage.writing => l10n.stageWriting,
        }),
      );
    }
    String refs(Finding f) => [
      for (final a in f.archive) '[A$a]',
      for (final s in f.sources) '[$s]',
    ].join(' ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.l,
        AppSpace.gutter,
        AppSpace.huge,
      ),
      children: [
        Text(r.question, style: AppType.headline),
        if (r.archive.isNotEmpty) ...[
          ResultHeading(l10n.inArchive),
          if (r.known.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s),
              child: Text(r.known, style: AppType.body),
            ),
          for (final (i, e) in r.archive.indexed)
            InkWell(
              onTap: () => context.push('/item/${e.item.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text('[A${i + 1}]', style: AppType.meta),
                    ),
                    Icon(kindIcon(e.item), size: 16, color: AppColors.ash),
                    const SizedBox(width: AppSpace.s),
                    Expanded(
                      child: Text(
                        e.title ?? e.preview.split('\n').first,
                        style: AppType.body.copyWith(fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (r.sources.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.xl),
            child: Text(l10n.nothingNew, style: AppType.body),
          ),
        if (r.findings.isNotEmpty) ...[
          ResultHeading(l10n.newFindings),
          for (final f in r.findings)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.m),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: AppType.body),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: f.text,
                        style: AppType.body,
                        children: [
                          if (refs(f).isNotEmpty)
                            TextSpan(text: '  ${refs(f)}', style: AppType.meta),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (r.gaps.isNotEmpty) ...[
          ResultHeading(l10n.stillOpen),
          for (final g in r.gaps)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s),
              child: Text(
                '—  $g',
                style: AppType.body.copyWith(color: AppColors.smoke),
              ),
            ),
        ],
        if (r.sources.isNotEmpty) ...[
          ResultHeading(l10n.sourcesHeading),
          for (final (i, s) in r.sources.indexed)
            SourceTile(
              index: i + 1,
              result: s,
              note: l10n.researchNote(r.question),
            ),
        ],
      ],
    );
  }
}
