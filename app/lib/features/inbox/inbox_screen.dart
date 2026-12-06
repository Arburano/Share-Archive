import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../capture/capture_sheet.dart';
import '../common/day_feed.dart';
import '../common/providers.dart';
import '../common/states.dart';
import '../../core/design/icons.dart';

/// Home: everything saved, newest first, grouped by day.
class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCaptureSheet(context),
        tooltip: 'Save a link, text or file',
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(AppIcons.plusBold),
      ),
      body: SafeArea(
        bottom: false,
        child: switch (items) {
          AsyncData(:final value) when value.isEmpty => EmptyState(
            icon: AppIcons.trayLight,
            title: 'Nothing saved yet',
            body:
                'Share a post, video or chat answer from any app, '
                'or tap + to paste a link or attach a file.',
            action: FilledButton(
              onPressed: () => showCaptureSheet(context),
              child: const Text('Save a link'),
            ),
          ),
          AsyncData(:final value) => RefreshIndicator(
            color: AppColors.paper,
            backgroundColor: AppColors.coal,
            onRefresh: () => ref.read(itemsProvider.notifier).reload(),
            child: CustomScrollView(
              slivers: [
                ...dayFeedSlivers(value),
                const SliverPadding(padding: EdgeInsets.only(bottom: 96)),
              ],
            ),
          ),
          AsyncError(:final error) => ErrorState(
            message: 'Could not open the archive folder: $error',
            onRetry: () => ref.invalidate(itemsProvider),
          ),
          _ => const LoadingState(),
        },
      ),
    );
  }
}
