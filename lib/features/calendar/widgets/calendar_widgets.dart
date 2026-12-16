import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/date_x.dart';
import '../../../core/widgets/month_grid.dart';
import '../cubit/calendar_cubit.dart';
import '../models/calendar_event.dart';

class CalendarMonthView extends StatelessWidget {
  const CalendarMonthView({super.key, required this.state});
  final CalendarState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CalendarCubit>();
    final today = DateTime.now().dateOnly;
    return MonthGrid(
      month: state.focused,
      spacing: 2,
      dayBuilder: (context, day) {
        final events = state.eventsOn(day);
        final selected = day.isSameDay(state.selected);
        final isToday = day.isSameDay(today);
        final types = events.map((e) => e.type).toSet().take(4).toList();
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => cubit.select(day),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: selected ? theme.colorScheme.primary : null,
              borderRadius: BorderRadius.circular(12),
              border: isToday && !selected ? Border.all(color: theme.colorScheme.primary) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: theme.textTheme.labelLarge?.copyWith(color: selected ? theme.colorScheme.onPrimary : null),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 5,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final t in types)
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: selected ? theme.colorScheme.onPrimary : t.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class CalendarYearView extends StatelessWidget {
  const CalendarYearView({super.key, required this.state});
  final CalendarState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final year = state.focused.year;
    var maxCount = 1;
    for (final e in state.events.entries) {
      final count = e.value.where((ev) => !state.hiddenTypes.contains(ev.type)).length;
      if (count > maxCount) maxCount = count;
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemCount: 12,
      itemBuilder: (context, i) {
        final month = DateTime(year, i + 1);
        final count = state.countInMonth(year, i + 1);
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.read<CalendarCubit>().openMonth(year, i + 1),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(DateFormat('MMM').format(month), style: theme.textTheme.labelLarge),
                    const Spacer(),
                    if (count > 0)
                      Text('$count', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary)),
                  ],
                ),
                const SizedBox(height: 4),
                MonthGrid(
                  month: month,
                  showWeekdays: false,
                  spacing: 1.5,
                  dayBuilder: (context, day) {
                    final n = state.eventsOn(day).length;
                    return Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: n == 0
                            ? theme.colorScheme.surfaceContainerHigh
                            : theme.colorScheme.primary.withValues(alpha: 0.25 + 0.75 * (n / maxCount).clamp(0, 1)),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class CalendarEventTile extends StatelessWidget {
  const CalendarEventTile({super.key, required this.event});
  final CalendarEvent event;

  @override
  Widget build(BuildContext context) {
    final route = switch (event.type) {
      CalendarEventType.goalDeadline ||
      CalendarEventType.goalCompleted ||
      CalendarEventType.milestone => event.refId == null ? null : Routes.goal(event.refId!),
      CalendarEventType.habit => event.refId == null ? null : Routes.habit(event.refId!),
      CalendarEventType.journal => event.refId == null ? null : Routes.entry(event.refId!),
      CalendarEventType.book => event.refId == null ? null : Routes.book(event.refId!),
      CalendarEventType.achievement => Routes.moments,
    };
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: event.type.color.withValues(alpha: 0.18),
        child: Icon(event.type.icon, color: event.type.color, size: 20),
      ),
      title: Text(event.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(event.type.label),
      trailing: route == null ? null : const Icon(Icons.chevron_right),
      onTap: route == null ? null : () => context.push(route),
    );
  }
}
