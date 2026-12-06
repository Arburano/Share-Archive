import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../common/day_feed.dart';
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
}
