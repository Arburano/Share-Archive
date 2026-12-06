import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import 'item_row.dart';

/// Items grouped by local day. Each day opens with a large weekday label
/// ("Today", "Yesterday", "Thursday") and its date; the label stays pinned
/// while its section scrolls.
List<Widget> dayFeedSlivers(
  List<ItemEntry> entries, {
  DateTime? now,
  String? highlight,
}) {
  final today = now ?? DateTime.now();
  final groups = <DateTime, List<ItemEntry>>{};
  for (final e in entries) {
    groups.putIfAbsent(dayOf(e.item.createdAt), () => []).add(e);
  }
  return [
    for (final MapEntry(key: day, value: items) in groups.entries)
      SliverMainAxisGroup(
        key: ValueKey(day),
        slivers: [
          PinnedHeaderSliver(
            child: DayHeader(
              label: dayLabel(day, today),
              date: dateLabel(day, today),
              count: items.length,
            ),
          ),
          SliverList.separated(
            itemCount: items.length,
            itemBuilder: (_, i) => ItemRow(
              key: ValueKey(items[i].item.id),
              entry: items[i],
              highlight: highlight,
            ),
            separatorBuilder: (_, _) => const Divider(
              indent: AppSpace.gutter + 20 + AppSpace.m,
              endIndent: 0,
            ),
          ),
        ],
      ),
  ];
}

/// "Today ............ 6 Dec · 3" — the typographic anchor of the feed.
class DayHeader extends StatelessWidget {
  const DayHeader({
    required this.label,
    required this.date,
    required this.count,
    super.key,
  });

  final String label;
  final String date;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.black,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.xxl,
        AppSpace.gutter,
        AppSpace.s,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(label, style: AppType.day)),
          Text(date, style: AppType.label.copyWith(color: AppColors.smoke)),
          const SizedBox(width: AppSpace.s),
          Text('$count', style: AppType.meta),
        ],
      ),
    );
  }
}
