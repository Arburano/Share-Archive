import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../capture/capture_sheet.dart';
import '../common/day_feed.dart';
import '../common/l10n.dart';
import '../common/providers.dart';
import '../common/states.dart';
import 'calendar_sheet.dart';

/// Home: everything saved, newest first, grouped by day. The calendar
/// narrows the feed to one day.
class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  DateTime? _day;

  Future<void> _pickDay(List<ItemEntry> entries) async {
    final counts = <DateTime, int>{};
    for (final e in entries) {
      final d = dayOf(e.item.createdAt);
      counts[d] = (counts[d] ?? 0) + 1;
    }
    final picked = await showItemCalendar(
      context,
      countsByDay: counts,
      selected: _day,
    );
    if (picked != null) setState(() => _day = picked);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(itemsProvider);
    final l10n = context.l10n;
    final all = items.value ?? const <ItemEntry>[];
    final shown = _day == null
        ? all
        : all.where((e) => dayOf(e.item.createdAt) == _day).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCaptureSheet(context),
        tooltip: l10n.captureTooltip,
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(AppIcons.plusBold),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              day: _day,
              onClearDay: () => setState(() => _day = null),
              onCalendar: all.isEmpty ? null : () => _pickDay(all),
            ),
            Expanded(
              child: switch (items) {
                AsyncData(:final value) when value.isEmpty => EmptyState(
                  icon: AppIcons.trayLight,
                  title: l10n.inboxEmptyTitle,
                  body: l10n.inboxEmptyBody,
                  action: FilledButton(
                    onPressed: () => showCaptureSheet(context),
                    child: Text(l10n.saveALink),
                  ),
                ),
                AsyncData() when shown.isEmpty => EmptyState(
                  icon: AppIcons.calendarBlankLight,
                  title: context.dateLabelOf(_day!),
                  body: l10n.dayFilterEmpty,
                  action: OutlinedButton(
                    onPressed: () => setState(() => _day = null),
                    child: Text(l10n.showAllDays),
                  ),
                ),
                AsyncData() => RefreshIndicator(
                  color: AppColors.paper,
                  backgroundColor: AppColors.coal,
                  onRefresh: () => ref.read(itemsProvider.notifier).reload(),
                  child: CustomScrollView(
                    slivers: [
                      ...dayFeedSlivers(shown),
                      if (_day != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpace.gutter),
                            child: OutlinedButton(
                              onPressed: () => setState(() => _day = null),
                              child: Text(l10n.showAllDays),
                            ),
                          ),
                        ),
                      const SliverPadding(padding: EdgeInsets.only(bottom: 96)),
                    ],
                  ),
                ),
                AsyncError(:final error) => ErrorState(
                  message: l10n.archiveOpenError('$error'),
                  onRetry: () => ref.invalidate(itemsProvider),
                ),
                _ => const LoadingState(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// "Inbox" or the chosen day, with calendar and settings buttons.
class _Header extends StatelessWidget {
  const _Header({
    required this.day,
    required this.onClearDay,
    required this.onCalendar,
  });

  final DateTime? day;
  final VoidCallback onClearDay;
  final VoidCallback? onCalendar;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s,
        AppSpace.s,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: day == null
                ? Text(l10n.navInbox, style: AppType.title)
                : Align(
                    alignment: Alignment.centerLeft,
                    child: InputChip(
                      label: Text(
                        '${context.dayLabelOf(day!)}, ${context.dateLabelOf(day!)}',
                      ),
                      labelStyle: AppType.label.copyWith(
                        fontSize: 14,
                        color: AppColors.black,
                      ),
                      backgroundColor: AppColors.paper,
                      deleteIcon: const Icon(AppIcons.x, size: 16),
                      deleteIconColor: AppColors.black,
                      deleteButtonTooltipMessage: l10n.showAllDays,
                      onDeleted: onClearDay,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                    ),
                  ),
          ),
          IconButton(
            tooltip: l10n.calendarTooltip,
            onPressed: onCalendar,
            icon: Icon(
              day == null ? AppIcons.calendarBlank : AppIcons.calendarBlankFill,
            ),
          ),
          IconButton(
            tooltip: l10n.settingsTooltip,
            onPressed: () => context.push('/settings'),
            icon: const Icon(AppIcons.gearSix),
          ),
        ],
      ),
    );
  }
}
