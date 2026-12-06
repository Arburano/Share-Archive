import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/dates.dart';
import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../../vault/project.dart';
import '../common/kind_icon.dart';
import '../common/providers.dart';
import '../common/states.dart';
import '../topics/new_topic_dialog.dart';
import '../../core/design/icons.dart';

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
            : const EmptyState(
                icon: AppIcons.trashLight,
                title: 'This item is gone',
                body: 'It was deleted or moved to the trash.',
              ),
      );
    }
    final item = entry.item;
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final notifier = ref.read(itemsProvider.notifier);
    final title = entry.title;
    final body = entry.preview;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: item.pinned ? 'Remove bookmark' : 'Bookmark',
            icon: Icon(
              item.pinned
                  ? AppIcons.bookmarkSimpleFill
                  : AppIcons.bookmarkSimple,
            ),
            onPressed: () => notifier.setPinned(item.id, pinned: !item.pinned),
          ),
          IconButton(
            tooltip: 'Copy text',
            icon: const Icon(AppIcons.copy),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: body.isEmpty ? (item.url ?? '') : body),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Copied')));
              }
            },
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(AppIcons.trash),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete this item?'),
                  content: const Text(
                    'It moves to the trash folder of the archive.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      child: const Text('Delete'),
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
                  '${dayLabel(item.createdAt, DateTime.now())}, '
                  '${dateLabel(item.createdAt, DateTime.now())} '
                  'at ${timeLabel(item.createdAt)}',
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
            Text('Topics', style: AppType.title),
            const SizedBox(height: AppSpace.m),
            Wrap(
              spacing: AppSpace.s,
              runSpacing: AppSpace.s,
              children: [
                for (final p in projects)
                  FilterChip(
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
                  label: const Text('New topic'),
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
            Text(
              'Processing: ${_statusSummary(item.status)}',
              style: AppType.meta,
            ),
          ],
        ),
      ),
    );
  }

  static String _statusSummary(Map<String, String> status) {
    if (status.isEmpty) return 'not started';
    final pending = status.values.where((s) => s == 'pending').length;
    if (pending == status.length) return 'queued';
    final done = status.values.where((s) => s == 'done' || s == 'skipped');
    return '${done.length} of ${status.length} steps done';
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
