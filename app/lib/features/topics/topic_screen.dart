import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../common/day_feed.dart';
import '../common/pipeline.dart';
import '../common/providers.dart';
import '../common/states.dart';
import '../../core/design/icons.dart';
import '../common/l10n.dart';

/// Items of one topic, or of a built-in list: `bookmarks`, `all`, `unsorted`.
class TopicScreen extends ConsumerWidget {
  const TopicScreen({required this.topicId, super.key});

  final String topicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(itemsProvider).value ?? const <ItemEntry>[];
    final projects = ref.watch(projectsProvider).value ?? const [];

    final project = projects.where((p) => p.id == topicId).firstOrNull;
    final (
      String title,
      String? description,
      List<ItemEntry> items,
    ) = switch (topicId) {
      'bookmarks' => (
        context.l10n.bookmarks,
        null,
        entries.where((e) => e.item.pinned).toList(),
      ),
      'all' => (context.l10n.allItems, null, entries),
      'unsorted' => (
        context.l10n.withoutTopic,
        null,
        entries.where((e) => e.item.projectIds.isEmpty).toList(),
      ),
      _ => () {
        final p = projects.where((p) => p.id == topicId).firstOrNull;
        return (
          p?.name ?? topicId,
          p?.description,
          entries.where((e) => e.item.projectIds.contains(topicId)).toList(),
        );
      }(),
    };

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(pinned: true, title: Text(title)),
          if (project != null)
            SliverToBoxAdapter(
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                ),
                secondary: Icon(
                  project.localOnly
                      ? AppIcons.lockSimple
                      : AppIcons.lockSimpleOpen,
                  color: AppColors.paper,
                ),
                value: project.localOnly,
                onChanged: (on) => _setPrivate(ref, project.id, on: on),
                title: Text(context.l10n.privateTopic, style: AppType.title),
                subtitle: Text(
                  project.localOnly
                      ? context.l10n.privateTopicOnNote
                      : context.l10n.privateTopicNote,
                  style: AppType.meta.copyWith(color: AppColors.smoke),
                ),
              ),
            ),
          if (description != null && description.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                0,
                AppSpace.gutter,
                AppSpace.s,
              ),
              sliver: SliverToBoxAdapter(
                child: Text(description, style: AppType.preview),
              ),
            ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: topicId == 'bookmarks'
                  ? EmptyState(
                      icon: AppIcons.bookmarkSimpleLight,
                      title: context.l10n.noBookmarksTitle,
                      body: context.l10n.noBookmarksBody,
                    )
                  : EmptyState(
                      icon: AppIcons.hashLight,
                      title: context.l10n.noTopicItemsTitle,
                      body: context.l10n.noTopicItemsBody,
                    ),
            )
          else ...[
            ...dayFeedSlivers(items),
            const SliverPadding(
              padding: EdgeInsets.only(bottom: AppSpace.huge),
            ),
          ],
        ],
      ),
    );
  }

  static Future<void> _setPrivate(
    WidgetRef ref,
    String id, {
    required bool on,
  }) async {
    await ref.read(projectsProvider.notifier).setLocalOnly(id, localOnly: on);
    // Turning privacy off lets skipped items go to AI processing.
    if (!on) await ref.read(pipelineProvider.notifier).kick();
  }
}
