import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/progress_ring.dart';
import '../../goals/models/goal_status.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../models/statistics_report.dart';

/// Donut chart of goals by status.
class StatusDonut extends StatelessWidget {
  const StatusDonut({super.key, required this.report});
  final StatisticsReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsCubit>().state;
    final sections = [
      for (final s in GoalStatus.values)
        if ((report.statusCounts[s.name] ?? 0) > 0)
          PieChartSectionData(
            value: report.statusCounts[s.name]!.toDouble(),
            color: s.color,
            radius: 22,
            showTitle: false,
          ),
    ];
    return Row(
      children: [
        SizedBox(
          width: 130,
          height: 130,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sections: sections.isEmpty
                      ? [
                          PieChartSectionData(
                            value: 1,
                            color: theme.colorScheme.surfaceContainerHigh,
                            radius: 22,
                            showTitle: false,
                          ),
                        ]
                      : sections,
                  centerSpaceRadius: 42,
                  sectionsSpace: 2,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${(report.completionRate * 100).round()}%', style: theme.textTheme.titleLarge),
                  Text('lived', style: theme.textTheme.labelSmall),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in GoalStatus.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: s.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(settings.statusLabel(s))),
                      Text('${report.statusCounts[s.name] ?? 0}', style: theme.textTheme.labelLarge),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text('Average progress ${(report.averageProgress * 100).round()}%', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// Completed vs total per category.
class CategoryBars extends StatelessWidget {
  const CategoryBars({super.key, required this.categories});
  final List<CategoryStat> categories;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (categories.isEmpty) return const Text('Add goals with categories to see this.');
    return Column(
      children: [
        for (final c in categories)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(c.name, style: theme.textTheme.bodyMedium)),
                    Text('${c.completed}/${c.total}', style: theme.textTheme.labelLarge),
                  ],
                ),
                const SizedBox(height: 4),
                SoftProgressBar(value: c.total == 0 ? 0 : c.completed / c.total, color: c.color, height: 8),
              ],
            ),
          ),
      ],
    );
  }
}

/// Stacked monthly accomplishments for the last 12 months.
class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({super.key, required this.months});
  final List<MonthStat> months;

  static const goalColor = Color(0xFF7D8F69);
  static const milestoneColor = Color(0xFFC9A66B);
  static const achievementColor = Color(0xFFC08C84);
  static const bookColor = Color(0xFF6F7F8C);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxY = months.fold<int>(0, (a, m) => m.total > a ? m.total : a);
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              maxY: (maxY == 0 ? 4 : maxY + 1).toDouble(),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(color: theme.colorScheme.outlineVariant, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: maxY <= 4 ? 1 : (maxY / 4).ceilToDouble(),
                    getTitlesWidget: (v, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(v.toInt().toString(), style: theme.textTheme.labelSmall),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        DateFormat('MMM').format(months[v.toInt()].month).substring(0, 1),
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < months.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: months[i].total.toDouble(),
                        width: 14,
                        borderRadius: BorderRadius.circular(4),
                        color: theme.colorScheme.surfaceContainerHigh,
                        rodStackItems: _stack(months[i]),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            _Key(color: goalColor, label: 'Goals'),
            _Key(color: milestoneColor, label: 'Milestones'),
            _Key(color: achievementColor, label: 'Unplanned'),
            _Key(color: bookColor, label: 'Books'),
          ],
        ),
      ],
    );
  }

  static List<BarChartRodStackItem> _stack(MonthStat m) {
    final items = <BarChartRodStackItem>[];
    var y = 0.0;
    for (final (value, color) in [
      (m.goals, goalColor),
      (m.milestones, milestoneColor),
      (m.achievements, achievementColor),
      (m.books, bookColor),
    ]) {
      if (value == 0) continue;
      items.add(BarChartRodStackItem(y, y + value, color));
      y += value;
    }
    return items;
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

/// Cumulative completed goals over the last 12 months.
class ProgressLineChart extends StatelessWidget {
  const ProgressLineChart({super.key, required this.months, required this.cumulative});
  final List<MonthStat> months;
  final List<int> cumulative;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final maxY = cumulative.isEmpty ? 0 : cumulative.reduce((a, b) => a > b ? a : b);
    return SizedBox(
      height: 170,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: (maxY == 0 ? 4 : maxY + 1).toDouble(),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(color: theme.colorScheme.outlineVariant, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: maxY <= 4 ? 1 : (maxY / 4).ceilToDouble(),
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(v.toInt().toString(), style: theme.textTheme.labelSmall),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 2,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(DateFormat('MMM').format(months[v.toInt()].month), style: theme.textTheme.labelSmall),
                ),
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (var i = 0; i < cumulative.length; i++) FlSpot(i.toDouble(), cumulative[i].toDouble())],
              isCurved: true,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.12)),
            ),
          ],
        ),
      ),
    );
  }
}
