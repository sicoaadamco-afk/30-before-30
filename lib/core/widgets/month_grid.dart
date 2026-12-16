import 'package:material_ui/material_ui.dart';

import '../utilities/date_x.dart';

/// A Monday-first month grid. Used by the habit history and the calendar.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.dayBuilder,
    this.showWeekdays = true,
    this.spacing = 4,
  });

  final DateTime month;
  final Widget Function(BuildContext context, DateTime day) dayBuilder;
  final bool showWeekdays;
  final double spacing;

  static const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final first = month.startOfMonth;
    final leading = first.weekday - 1;
    final days = first.daysInMonth;
    final cells = leading + days;
    final rows = (cells / 7).ceil();
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showWeekdays)
          Row(
            children: [
              for (final l in weekdayLetters)
                Expanded(
                  child: Center(
                    child: Text(
                      l,
                      style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ),
            ],
          ),
        if (showWeekdays) SizedBox(height: spacing * 2),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: EdgeInsets.only(bottom: spacing),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: spacing / 2),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: () {
                          final index = r * 7 + c - leading;
                          if (index < 0 || index >= days) return const SizedBox.shrink();
                          return dayBuilder(context, DateTime(month.year, month.month, index + 1));
                        }(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
