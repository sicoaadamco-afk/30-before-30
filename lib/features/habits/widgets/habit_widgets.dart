import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/date_x.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/month_grid.dart';
import '../cubit/habits_cubit.dart';
import '../models/habit.dart';
import '../models/habit_stats.dart';

class HabitTile extends StatelessWidget {
  const HabitTile({super.key, required this.habit, required this.stats});
  final Habit habit;
  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = stats.today;
    final doneToday = stats.isDoneOn(today);
    final periodLabel = habit.frequency == HabitFrequency.daily
        ? null
        : '${stats.countInPeriod(today)}/${habit.targetCount} this ${habit.frequency.unit}';
    return AppCard(
      onTap: () => context.push(Routes.habit(habit.id)),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconBadge(iconKey: habit.iconKey, color: habit.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(habit.title, style: theme.textTheme.titleMedium),
                    Text(
                      [
                        habit.scheduleLabel,
                        ?periodLabel,
                        if (stats.currentStreak > 0) '${stats.currentStreak} streak',
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (habit.isScheduledOn(today))
                IconButton(
                  tooltip: doneToday ? 'Undo today' : 'Mark done today',
                  iconSize: 30,
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Icon(
                      doneToday ? Icons.check_circle : Icons.radio_button_unchecked,
                      key: ValueKey(doneToday),
                      color: doneToday ? habit.color : theme.colorScheme.outline,
                    ),
                  ),
                  onPressed: () async {
                    final result = await context.read<HabitsCubit>().toggle(habit.id, today);
                    if (context.mounted) AppFeedback.result(context, result);
                  },
                )
              else
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('Rest day', style: theme.textTheme.labelSmall),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _WeekDots(habit: habit, stats: stats),
        ],
      ),
    );
  }
}

class _WeekDots extends StatelessWidget {
  const _WeekDots({required this.habit, required this.stats});
  final Habit habit;
  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final days = [for (var i = 6; i >= 0; i--) stats.today.subtract(Duration(days: i))];
    return Row(
      children: [
        for (final d in days)
          Expanded(
            child: Column(
              children: [
                Text(MonthGrid.weekdayLetters[d.weekday - 1], style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 4),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: stats.isDoneOn(d) ? habit.color : Colors.transparent,
                    border: Border.all(
                      color: habit.isScheduledOn(d) ? habit.color.withValues(alpha: 0.5) : scheme.outlineVariant,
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

/// Month calendar where each day can be toggled.
class HabitMonthCalendar extends StatelessWidget {
  const HabitMonthCalendar({super.key, required this.habit, required this.stats, required this.month});
  final Habit habit;
  final HabitStats stats;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MonthGrid(
      month: month,
      dayBuilder: (context, day) {
        final done = stats.isDoneOn(day);
        final future = day.isAfter(stats.today);
        final isToday = day.isSameDay(stats.today);
        return InkWell(
          customBorder: const CircleBorder(),
          onTap: future
              ? null
              : () async {
                  final result = await context.read<HabitsCubit>().toggle(habit.id, day);
                  if (context.mounted) AppFeedback.result(context, result);
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? habit.color : (habit.isScheduledOn(day) ? habit.color.withValues(alpha: 0.08) : null),
              border: isToday ? Border.all(color: theme.colorScheme.onSurface, width: 1.5) : null,
            ),
            alignment: Alignment.center,
            child: Text(
              '${day.day}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: done ? Colors.white : (future ? theme.colorScheme.outline : theme.colorScheme.onSurface),
              ),
            ),
          ),
        );
      },
    );
  }
}
