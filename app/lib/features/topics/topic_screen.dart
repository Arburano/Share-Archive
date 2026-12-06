import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../common/day_feed.dart';
import '../common/providers.dart';
import '../common/states.dart';
import '../../core/design/icons.dart';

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
        'Bookmarks',
        null,
        entries.where((e) => e.item.pinned).toList(),
      ),
      'all' => ('All items', null, entries),
      'unsorted' => (
        'Without a topic',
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
                  ? const EmptyState(
                      icon: AppIcons.bookmarkSimpleLight,
                      title: 'No bookmarks yet',
                      body:
                          'Open an item and tap the bookmark icon to keep it here.',
                    )
                  : const EmptyState(
                      icon: AppIcons.hashLight,
                      title: 'No items here yet',
                      body: 'Open an item and choose this topic for it.',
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
