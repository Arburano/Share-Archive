import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../common/kind_icon.dart';
import '../common/l10n.dart';
import '../common/providers.dart';
import '../common/states.dart';

/// Deleted items: restore, delete for good, empty the trash.
class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final trash = ref.watch(trashProvider);
    final entries = trash.value ?? const <ItemEntry>[];
    final notifier = ref.read(trashProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.trash),
        actions: [
          if (entries.isNotEmpty)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(l10n.emptyTrashTitle),
                    content: Text(l10n.emptyTrashBody),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(l10n.cancel),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(l10n.emptyTrash),
                      ),
                    ],
                  ),
                );
                if (ok ?? false) await notifier.empty();
              },
              child: Text(l10n.emptyTrash),
            ),
        ],
      ),
      body: switch (trash) {
        AsyncData() when entries.isEmpty => EmptyState(
          icon: AppIcons.trashLight,
          title: l10n.trashEmptyTitle,
          body: l10n.trashEmptyBody,
        ),
        AsyncData() => ListView.separated(
          itemCount: entries.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (_, i) {
            final e = entries[i];
            final deleted = DateTime.tryParse(
              e.item.json['deletedAt'] as String? ?? '',
            );
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.m,
                AppSpace.s,
                AppSpace.m,
              ),
              child: Row(
                children: [
                  Icon(kindIcon(e.item), size: 20, color: AppColors.ash),
                  const SizedBox(width: AppSpace.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.title ?? e.preview.split('\n').first,
                          style: AppType.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (deleted != null)
                          Text(
                            l10n.deletedOn(context.dateLabelOf(deleted)),
                            style: AppType.meta,
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.restore,
                    icon: const Icon(AppIcons.arrowCounterClockwise),
                    onPressed: () async {
                      await notifier.restore(e.item.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(l10n.restored)));
                      }
                    },
                  ),
                  IconButton(
                    tooltip: l10n.deleteForever,
                    icon: const Icon(AppIcons.x),
                    color: AppColors.danger,
                    onPressed: () => notifier.purge(e.item.id),
                  ),
                ],
              ),
            );
          },
        ),
        AsyncError(:final error) => ErrorState(message: '$error'),
        _ => const LoadingState(),
      },
    );
  }
}
