import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../common/providers.dart';
import 'activity_chart.dart';
import 'new_topic_dialog.dart';
import '../../core/design/icons.dart';

/// Bookmarks, all items, and every topic with its item count.
class TopicsScreen extends ConsumerWidget {
  const TopicsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(itemsProvider).value ?? const <ItemEntry>[];
    final projects = ref.watch(projectsProvider).value ?? const [];
    final pinned = entries.where((e) => e.item.pinned).length;
    final unsorted = entries.where((e) => e.item.projectIds.isEmpty).length;
    int countOf(String id) =>
        entries.where((e) => e.item.projectIds.contains(id)).length;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpace.huge),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.l,
                AppSpace.gutter,
                AppSpace.xxl,
              ),
              child: Text('Topics', style: AppType.screen),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: ActivityChart(entries: entries),
            ),
            const SizedBox(height: AppSpace.xxl),
            _TopicRow(
              icon: AppIcons.bookmarkSimpleFill,
              title: 'Bookmarks',
              subtitle: 'Items you marked to keep at hand',
              count: pinned,
              onTap: () => context.push('/topic/bookmarks'),
            ),
            _TopicRow(
              icon: AppIcons.stack,
              title: 'All items',
              subtitle: 'Everything, by date',
              count: entries.length,
              onTap: () => context.push('/topic/all'),
            ),
            _TopicRow(
              icon: AppIcons.circleDashed,
              title: 'Without a topic',
              subtitle: 'Waiting to be sorted',
              count: unsorted,
              onTap: () => context.push('/topic/unsorted'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.xxxl,
                AppSpace.s,
                AppSpace.s,
              ),
              child: Row(
                children: [
                  Expanded(child: Text('Your topics', style: AppType.headline)),
                  TextButton.icon(
                    onPressed: () => showNewTopicDialog(context, ref),
                    icon: const Icon(AppIcons.plus, size: 18),
                    label: const Text('New topic'),
                  ),
                ],
              ),
            ),
            if (projects.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                  vertical: AppSpace.s,
                ),
                child: Text(
                  'Create topics for your projects and interests. '
                  'Items can then be sorted into them by hand, '
                  'and later by AI.',
                  style: AppType.preview,
                ),
              ),
            for (final p in projects)
              _TopicRow(
                icon: AppIcons.hash,
                title: p.name,
                subtitle: p.description.isEmpty ? null : p.description,
                count: countOf(p.id),
                onTap: () => context.push('/topic/${p.id}'),
              ),
          ],
        ),
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.icon,
    required this.title,
    required this.count,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: AppSpace.m,
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.paper),
            const SizedBox(width: AppSpace.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppType.title),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppType.meta.copyWith(color: AppColors.smoke),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Text(
              '$count',
              style: AppType.label.copyWith(color: AppColors.smoke),
            ),
            const SizedBox(width: AppSpace.s),
            const Icon(AppIcons.caretRight, size: 16, color: AppColors.ash),
          ],
        ),
      ),
    );
  }
}
