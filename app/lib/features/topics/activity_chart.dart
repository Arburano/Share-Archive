import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/design/tokens.dart';
import '../../vault/item.dart';
import '../common/l10n.dart';

/// Bars of items saved per day over the last [days] days; today is white.
class ActivityChart extends StatelessWidget {
  const ActivityChart({required this.entries, this.days = 14, super.key});

  final List<ItemEntry> entries;
  final int days;

  @override
  Widget build(BuildContext context) {
    final today = dayOf(DateTime.now());
    final counts = List<int>.filled(days, 0);
    for (final e in entries) {
      final diff = today.difference(dayOf(e.item.createdAt)).inDays;
      if (diff >= 0 && diff < days) counts[days - 1 - diff]++;
    }
    final total = counts.fold<int>(0, (a, b) => a + b);
    final maxY = counts.fold<int>(1, (a, b) => b > a ? b : a).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('$total', style: AppType.day),
            const SizedBox(width: AppSpace.s),
            Expanded(
              child: Text(
                context.l10n.savedInLastDays(days),
                style: AppType.label.copyWith(color: AppColors.smoke),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.l),
        SizedBox(
          height: 72,
          child: BarChart(
            duration: AppMotion.reduced(context)
                ? Duration.zero
                : AppMotion.slow,
            curve: AppMotion.curve,
            BarChartData(
              maxY: maxY,
              alignment: BarChartAlignment.spaceBetween,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              barTouchData: const BarTouchData(enabled: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                topTitles: const AxisTitles(),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 20,
                    getTitlesWidget: (value, meta) {
                      final day = today.subtract(
                        Duration(days: days - 1 - value.toInt()),
                      );
                      return SideTitleWidget(
                        meta: meta,
                        space: 6,
                        child: Text(
                          weekdayInitial(day, locale: context.lang),
                          style: AppType.meta.copyWith(fontSize: 11),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < days; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: counts[i] == 0
                            ? maxY * 0.04
                            : counts[i].toDouble(),
                        width: 10,
                        color: i == days - 1
                            ? AppColors.white
                            : counts[i] == 0
                            ? AppColors.graphite
                            : AppColors.ash,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
