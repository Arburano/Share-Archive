import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/dates.dart';
import '../../core/design/tokens.dart';
import '../../pipeline/enrich.dart';
import '../../vault/item.dart';
import '../../vault/project.dart';
import '../common/kind_icon.dart';
import '../common/pipeline.dart';
import '../research/fact_check_view.dart';
import '../common/providers.dart';
import '../common/states.dart';
import '../topics/new_topic_dialog.dart';
import '../../core/design/icons.dart';
import '../common/l10n.dart';

/// One item: its text, link, files, note, topics; bookmark and delete.
class ItemScreen extends ConsumerWidget {
  const ItemScreen({required this.itemId, super.key});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(itemsProvider).value;
    final entry = entries == null ? null : findEntry(entries, itemId);
    if (entry == null) {
      return Scaffold(
        appBar: AppBar(),
        body: entries == null
            ? const LoadingState()
            : EmptyState(
                icon: AppIcons.trashLight,
                title: context.l10n.itemGoneTitle,
                body: context.l10n.itemGoneBody,
              ),
      );
    }
    final item = entry.item;
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final notifier = ref.read(itemsProvider.notifier);
    final title = entry.title;
    final body = entry.preview;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: l10n.factCheck,
            icon: const Icon(AppIcons.sealCheck),
            onPressed: () => _factCheck(context, ref, entry),
          ),
          IconButton(
            tooltip: item.pinned ? l10n.removeBookmark : l10n.bookmark,
            icon: Icon(
              item.pinned
                  ? AppIcons.bookmarkSimpleFill
                  : AppIcons.bookmarkSimple,
            ),
            onPressed: () => notifier.setPinned(item.id, pinned: !item.pinned),
          ),
          IconButton(
            tooltip: l10n.copyText,
            icon: const Icon(AppIcons.copy),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: body.isEmpty ? (item.url ?? '') : body),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l10n.copied)));
              }
            },
          ),
          IconButton(
            tooltip: l10n.delete,
            icon: const Icon(AppIcons.trash),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(l10n.deleteItemTitle),
                  content: Text(l10n.deleteItemBody),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(l10n.cancel),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      child: Text(l10n.delete),
                    ),
                  ],
                ),
              );
              if (ok ?? false) {
                await notifier.delete(item.id);
                if (context.mounted) context.pop();
              }
            },
          ),
        ],
      ),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s,
            AppSpace.gutter,
            AppSpace.huge,
          ),
          children: [
            Row(
              children: [
                Icon(kindIcon(item), size: 16, color: AppColors.ash),
                const SizedBox(width: AppSpace.s),
                Text(
                  l10n.savedAt(
                    context.dayLabelOf(item.createdAt),
                    context.dateLabelOf(item.createdAt),
                    timeLabel(item.createdAt),
                  ),
                  style: AppType.meta,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.m),
            if (title != null) ...[
              Text(title, style: AppType.headline),
              const SizedBox(height: AppSpace.l),
            ],
            if (item.url != null) ...[
              _LinkLine(url: item.url!),
              const SizedBox(height: AppSpace.l),
            ],
            if (item.userNote != null) ...[
              Container(
                padding: const EdgeInsets.only(left: AppSpace.m),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: AppColors.ash, width: 2),
                  ),
                ),
                child: Text(
                  item.userNote!,
                  style: AppType.body.copyWith(color: AppColors.smoke),
                ),
              ),
              const SizedBox(height: AppSpace.l),
            ],
            if (item.aiSummary != null) ...[
              Text(item.aiSummary!, style: AppType.body),
              const SizedBox(height: AppSpace.l),
            ],
            if (item.keyPoints.isNotEmpty) ...[
              Text(l10n.keyPoints, style: AppType.title),
              const SizedBox(height: AppSpace.s),
              for (final point in item.keyPoints)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('•  ', style: AppType.body),
                      Expanded(child: Text(point, style: AppType.body)),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpace.l),
            ],
            if (item.tags.isNotEmpty) ...[
              Text(
                item.tags.map((t) => '#$t').join('  '),
                style: AppType.meta.copyWith(color: AppColors.smoke),
              ),
              const SizedBox(height: AppSpace.l),
            ],
            for (final m in item.media.where((m) => m.isImage)) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: Image.file(
                  File(m.absolutePath),
                  fit: BoxFit.fitWidth,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: AppSpace.m),
            ],
            for (final m in item.media.where((m) => !m.isImage))
              _FileTile(media: m),
            if (body.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s),
              Text(body, style: AppType.body),
            ],
            const SizedBox(height: AppSpace.xxxl),
            const Divider(),
            const SizedBox(height: AppSpace.l),
            Text(l10n.topicsHeading, style: AppType.title),
            const SizedBox(height: AppSpace.m),
            Wrap(
              spacing: AppSpace.s,
              runSpacing: AppSpace.s,
              children: [
                for (final p in projects)
                  FilterChip(
                    avatar: p.localOnly
                        ? Icon(
                            AppIcons.lockSimple,
                            size: 14,
                            color: item.projectIds.contains(p.id)
                                ? AppColors.black
                                : AppColors.smoke,
                          )
                        : null,
                    label: Text(p.name),
                    selected: item.projectIds.contains(p.id),
                    showCheckmark: false,
                    labelStyle: AppType.label.copyWith(
                      fontSize: 14,
                      color: item.projectIds.contains(p.id)
                          ? AppColors.black
                          : AppColors.smoke,
                    ),
                    backgroundColor: AppColors.graphite,
                    selectedColor: AppColors.paper,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onSelected: (on) {
                      final ids = [...item.projectIds];
                      on ? ids.add(p.id) : ids.remove(p.id);
                      notifier.setProjects(item.id, ids);
                    },
                  ),
                ActionChip(
                  avatar: const Icon(AppIcons.plus, size: 16),
                  label: Text(l10n.newTopic),
                  labelStyle: AppType.label.copyWith(fontSize: 14),
                  backgroundColor: AppColors.black,
                  side: const BorderSide(color: AppColors.line),
                  shape: const StadiumBorder(),
                  onPressed: () async {
                    final p = await showNewTopicDialog(context, ref);
                    if (p != null) {
                      await notifier.setProjects(item.id, [
                        ...item.projectIds,
                        p.id,
                      ]);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xxl),
            _SavedFactCheck(entry: entry),
            Text(_statusSummary(l10n, item.status), style: AppType.meta),
            _EnrichNotice(entry: entry),
          ],
        ),
      ),
    );
  }

  static void _factCheck(BuildContext context, WidgetRef ref, ItemEntry e) {
    final private = ref.read(privateTopicIdsProvider);
    if (e.item.projectIds.any(private.contains)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.privateItemNoAi)));
      return;
    }
    showFactCheckSheet(context, e);
  }

  static String _statusSummary(
    AppLocalizations l10n,
    Map<String, String> status,
  ) {
    if (status.isEmpty) return l10n.processingNotStarted;
    final pending = status.values.where((s) => s == 'pending').length;
    if (pending == status.length) return l10n.processingQueued;
    final done = status.values.where((s) => s == 'done' || s == 'skipped');
    return l10n.processingSteps(done.length, status.length);
  }
}

class _LinkLine extends StatelessWidget {
  const _LinkLine({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.control),
      onTap: () =>
          launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
        child: Row(
          children: [
            Expanded(
              child: Text(
                url,
                style: AppType.label.copyWith(
                  color: AppColors.paper,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.ash,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpace.s),
            const Icon(AppIcons.arrowUpRight, size: 18, color: AppColors.smoke),
          ],
        ),
      ),
    );
  }
}

class _FileTile extends StatelessWidget {
  const _FileTile({required this.media});

  final MediaFile media;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.control),
      onTap: () => OpenFilex.open(media.absolutePath, type: media.mime),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpace.s),
        padding: const EdgeInsets.all(AppSpace.m),
        decoration: BoxDecoration(
          color: AppColors.coal,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Row(
          children: [
            Icon(fileIcon(media), size: 24, color: AppColors.paper),
            const SizedBox(width: AppSpace.m),
            Expanded(
              child: Text(
                media.name,
                style: AppType.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (media.bytes != null)
              Text(formatBytes(media.bytes!), style: AppType.meta),
          ],
        ),
      ),
    );
  }
}

/// Why an item has no AI summary yet, with Retry after a failure.
class _EnrichNotice extends ConsumerWidget {
  const _EnrichNotice({required this.entry});

  final ItemEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final item = entry.item;
    final state = item.status['enrich'];
    final text = switch (state) {
      'failed' => l10n.enrichFailed(item.errors['enrich'] ?? '?'),
      'waiting_quota' => l10n.enrichWaitingQuota,
      'skipped' => l10n.enrichSkipped,
      'pending'
          when EnrichStep.readiness(entry) == EnrichReadiness.needsContent =>
        l10n.enrichWaitingContent,
      _ => null,
    };
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: AppType.meta.copyWith(color: AppColors.smoke),
            ),
          ),
          if (state == 'failed')
            TextButton(
              onPressed: () =>
                  ref.read(pipelineProvider.notifier).retry(item.id),
              child: Text(l10n.retry),
            ),
        ],
      ),
    );
  }
}

/// Runs a fact check of [e] in a sheet; the report is saved with the item.
Future<void> showFactCheckSheet(BuildContext context, ItemEntry e) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.l,
            AppSpace.gutter,
            AppSpace.huge,
          ),
          children: [
            Text(ctx.l10n.factCheck, style: AppType.headline),
            const SizedBox(height: AppSpace.l),
            FactCheckRunner(text: factCheckText(e), itemId: e.item.id),
          ],
        ),
      ),
    );

/// The item's saved fact check, if any.
class _SavedFactCheck extends ConsumerWidget {
  const _SavedFactCheck({required this.entry});

  final ItemEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(factCheckProvider(entry.item.id)).value;
    if (report == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final local = report.checkedAt.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.factCheck, style: AppType.title)),
              TextButton(
                onPressed: () => showFactCheckSheet(context, entry),
                child: Text(l10n.checkAgain),
              ),
            ],
          ),
          Text(
            l10n.checkedOn(
              '${context.dateLabelOf(dayOf(local))}, ${timeLabel(local)}',
            ),
            style: AppType.meta,
          ),
          const SizedBox(height: AppSpace.m),
          FactCheckReportView(report: report),
        ],
      ),
    );
  }
}
