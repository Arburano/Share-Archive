import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../common/l10n.dart';

/// Month calendar of saved items. Days with items are bright and carry a
/// dot; tapping one returns that day. Days without items are dimmed.
Future<DateTime?> showItemCalendar(
  BuildContext context, {
  required Map<DateTime, int> countsByDay,
  DateTime? selected,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.l,
        0,
        AppSpace.l,
        AppSpace.xxl,
      ),
      child: ItemCalendar(countsByDay: countsByDay, selected: selected),
    ),
  );
}

class ItemCalendar extends StatefulWidget {
  const ItemCalendar({required this.countsByDay, this.selected, super.key});

  /// Local days (see [dayOf]) → number of items saved that day.
  final Map<DateTime, int> countsByDay;
  final DateTime? selected;

  @override
  State<ItemCalendar> createState() => _ItemCalendarState();
}

class _ItemCalendarState extends State<ItemCalendar> {
  late DateTime _month;
  late final DateTime _first;
  late final DateTime _last;

  @override
  void initState() {
    super.initState();
    final today = dayOf(DateTime.now());
    final days = widget.countsByDay.keys.toList()..sort();
    final start = days.isEmpty ? today : days.first;
    _first = DateTime(start.year, start.month);
    _last = DateTime(today.year, today.month);
    final focus = widget.selected ?? today;
    _month = DateTime(focus.year, focus.month);
  }

  bool get _canGoBack => _month.isAfter(_first);
  bool get _canGoForward => _month.isBefore(_last);

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final firstWeekday = MaterialLocalizations.of(
      context,
    ).firstDayOfWeekIndex; // 0 = Sunday
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);
    // DateTime.weekday: Monday = 1 … Sunday = 7.
    final leading = (_month.weekday % 7 - firstWeekday) % 7;
    final today = dayOf(DateTime.now());
    final monthTotal = [
      for (var d = 1; d <= daysInMonth; d++)
        widget.countsByDay[DateTime(_month.year, _month.month, d)] ?? 0,
    ].fold<int>(0, (a, b) => a + b);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(width: AppSpace.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    monthLabel(_month, locale: lang),
                    style: AppType.headline,
                  ),
                  Text(
                    context.l10n.itemsCount(monthTotal),
                    style: AppType.meta,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: _canGoBack ? () => _shift(-1) : null,
              icon: const Icon(AppIcons.caretLeft),
              color: AppColors.paper,
              disabledColor: AppColors.line,
            ),
            IconButton(
              onPressed: _canGoForward ? () => _shift(1) : null,
              icon: const Icon(AppIcons.caretRight),
              color: AppColors.paper,
              disabledColor: AppColors.line,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.l),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    weekdayInitial(
                      // 2023-01-01 was a Sunday.
                      DateTime(2023, 1, 1 + (firstWeekday + i) % 7),
                      locale: lang,
                    ),
                    style: AppType.meta,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s),
        AnimatedSwitcher(
          duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.fast,
          child: GridView.count(
            key: ValueKey(_month),
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < leading; i++) const SizedBox.shrink(),
              for (var d = 1; d <= daysInMonth; d++)
                _DayCell(
                  day: DateTime(_month.year, _month.month, d),
                  count:
                      widget.countsByDay[DateTime(
                        _month.year,
                        _month.month,
                        d,
                      )] ??
                      0,
                  isToday: DateTime(_month.year, _month.month, d) == today,
                  isSelected:
                      widget.selected != null &&
                      DateTime(_month.year, _month.month, d) ==
                          dayOf(widget.selected!),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.count,
    required this.isToday,
    required this.isSelected,
  });

  final DateTime day;
  final int count;
  final bool isToday;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final has = count > 0;
    final fg = isSelected
        ? AppColors.black
        : has
        ? AppColors.paper
        : AppColors.ash;
    return Semantics(
      button: has,
      label: '${context.dateLabelOf(day)}, ${context.l10n.itemsCount(count)}',
      excludeSemantics: true,
      child: InkResponse(
        onTap: has ? () => Navigator.of(context).pop(day) : null,
        radius: 24,
        child: Center(
          child: AnimatedContainer(
            duration: AppMotion.fast,
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? AppColors.white : Colors.transparent,
              border: isToday && !isSelected
                  ? Border.all(color: AppColors.ash)
                  : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: AppType.label.copyWith(
                    color: fg,
                    fontWeight: has ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if (has)
                  Positioned(
                    bottom: 5,
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected ? AppColors.black : AppColors.smoke,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
