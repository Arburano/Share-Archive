import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../pipeline/fact_check.dart';
import '../../vault/item.dart';
import '../common/kind_icon.dart';
import '../common/l10n.dart';
import '../common/pipeline.dart';
import '../common/providers.dart';
import 'ai_error.dart';
import 'source_tile.dart';

/// Saved fact check of an item (`factcheck.json`), or null.
final factCheckProvider = FutureProvider.family<FactCheckReport?, String>((
  ref,
  itemId,
) async {
  final vault = await ref.watch(vaultProvider.future);
  final json = await vault.readItemLayer(itemId, 'factcheck.json');
  return json == null ? null : FactCheckReport.fromJson(json);
});

/// Runs a fact check of [text]; with [itemId] the report is saved as the
/// item's `factcheck.json`.
class FactCheckRunner extends ConsumerStatefulWidget {
  const FactCheckRunner({required this.text, this.itemId, super.key});

  final String text;
  final String? itemId;

  @override
  ConsumerState<FactCheckRunner> createState() => _FactCheckRunnerState();
}

class _FactCheckRunnerState extends ConsumerState<FactCheckRunner> {
  FactCheckStage _stage = FactCheckStage.claims;
  FactCheckReport? _report;
  Object? _error;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(FactCheckRunner old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.itemId != widget.itemId) _start();
  }

  Future<void> _start() async {
    final run = ++_run;
    setState(() {
      _stage = FactCheckStage.claims;
      _report = null;
      _error = null;
    });
    try {
      final checker = await ref.read(factCheckerProvider.future);
      final report = await checker.check(
        widget.text,
        onStage: (s) {
          if (mounted && run == _run) setState(() => _stage = s);
        },
      );
      final id = widget.itemId;
      if (id != null) {
        final vault = await ref.read(vaultProvider.future);
        await vault.writeItemLayer(id, 'factcheck.json', report.toJson());
        ref.invalidate(factCheckProvider(id));
      }
      if (mounted && run == _run) setState(() => _report = report);
    } on Object catch (e) {
      if (mounted && run == _run) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(aiErrorText(context, _error!), style: AppType.body),
          const SizedBox(height: AppSpace.m),
          OutlinedButton(onPressed: _start, child: Text(l10n.retry)),
        ],
      );
    }
    final report = _report;
    if (report == null) {
      return StageLine(switch (_stage) {
        FactCheckStage.claims => l10n.stageClaims,
        FactCheckStage.searching => l10n.stageSearching,
        FactCheckStage.judging => l10n.stageJudging,
      });
    }
    return FactCheckReportView(report: report);
  }
}

/// Verdict per claim with its sources.
class FactCheckReportView extends StatelessWidget {
  const FactCheckReportView({required this.report, super.key});

  final FactCheckReport report;

  static (IconData, String) verdictLook(BuildContext context, Verdict v) {
    final l10n = context.l10n;
    return switch (v) {
      Verdict.supported => (AppIcons.checkCircleFill, l10n.verdictSupported),
      Verdict.contradicted => (AppIcons.xCircleFill, l10n.verdictContradicted),
      Verdict.mixed => (AppIcons.circleHalfFill, l10n.verdictMixed),
      Verdict.unverified => (AppIcons.question, l10n.verdictUnverified),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (report.claims.isEmpty) {
      return Text(l10n.noClaims, style: AppType.body);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (report.summary.isNotEmpty) ...[
          Text(report.summary, style: AppType.body),
          const SizedBox(height: AppSpace.m),
        ],
        for (final c in report.claims) _ClaimTile(check: c),
        if (report.sources.isNotEmpty) ...[
          ResultHeading(l10n.sourcesHeading),
          for (final (i, s) in report.sources.indexed)
            SourceTile(index: i + 1, result: s),
        ],
      ],
    );
  }
}

class _ClaimTile extends StatelessWidget {
  const _ClaimTile({required this.check});

  final ClaimCheck check;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = FactCheckReportView.verdictLook(
      context,
      check.verdict,
    );
    final strong =
        check.verdict == Verdict.supported ||
        check.verdict == Verdict.contradicted;
    final refs = check.sources.map((s) => '[$s]').join(' ');
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.m),
      padding: const EdgeInsets.all(AppSpace.l),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: strong ? AppColors.white : AppColors.smoke,
              ),
              const SizedBox(width: AppSpace.s),
              Text(
                label,
                style: AppType.label.copyWith(
                  fontWeight: FontWeight.w600,
                  color: strong ? AppColors.white : AppColors.smoke,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s),
          Text(check.claim, style: AppType.body.copyWith(fontSize: 15)),
          if (check.explanation.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s),
            Text.rich(
              TextSpan(
                text: check.explanation,
                style: AppType.meta.copyWith(color: AppColors.smoke),
                children: [
                  if (refs.isNotEmpty)
                    TextSpan(text: '  $refs', style: AppType.meta),
                ],
              ),
            ),
          ],
          if (check.basis == VerdictBasis.modelKnowledge &&
              check.verdict != Verdict.unverified) ...[
            const SizedBox(height: AppSpace.xs),
            Text(context.l10n.basisModel, style: AppType.meta),
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet to pick one item to fact-check (private topics excluded).
Future<ItemEntry?> pickItemToCheck(
  BuildContext context,
  List<ItemEntry> entries,
  Set<String> privateTopics,
) {
  final query = TextEditingController();
  final choices = [
    for (final e in entries)
      if (!e.item.projectIds.any(privateTopics.contains) &&
          e.text.trim().isNotEmpty)
        e,
  ];
  return showModalBottomSheet<ItemEntry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      builder: (ctx, scroll) => ListenableBuilder(
        listenable: query,
        builder: (ctx, _) {
          final q = query.text.trim().toLowerCase();
          final shown = q.isEmpty
              ? choices
              : choices
                    .where(
                      (e) =>
                          (e.title ?? '').toLowerCase().contains(q) ||
                          e.text.toLowerCase().contains(q),
                    )
                    .toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  AppSpace.l,
                  AppSpace.gutter,
                  AppSpace.s,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ctx.l10n.pickItemTitle, style: AppType.headline),
                    const SizedBox(height: AppSpace.m),
                    TextField(
                      controller: query,
                      style: AppType.body,
                      decoration: InputDecoration(
                        hintText: ctx.l10n.findHint,
                        prefixIcon: const Icon(
                          AppIcons.magnifyingGlass,
                          size: 20,
                          color: AppColors.ash,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scroll,
                  itemCount: shown.length,
                  itemBuilder: (ctx, i) {
                    final e = shown[i];
                    return ListTile(
                      leading: Icon(kindIcon(e.item), color: AppColors.ash),
                      title: Text(
                        e.title ?? e.preview.split('\n').first,
                        style: AppType.title.copyWith(fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        e.item.aiSummary ?? e.preview,
                        style: AppType.meta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => Navigator.pop(ctx, e),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// The text of an item that a fact check reads.
String factCheckText(ItemEntry e) =>
    [if (e.title != null) e.title!, e.text].join('\n\n');
