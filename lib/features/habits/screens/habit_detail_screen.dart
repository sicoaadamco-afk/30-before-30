import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/date_x.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../goals/cubit/goals_cubit.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/habits_cubit.dart';
import '../models/habit.dart';
import '../widgets/habit_widgets.dart';

class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({super.key, required this.habitId});
  final String habitId;

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  // Which month the calendar is showing: purely presentational.
  DateTime _month = DateTime.now().startOfMonth;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<HabitsCubit>().state;
    final habit = state.byId(widget.habitId);
    if (habit == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.repeat, title: 'Habit not found', message: 'It may have been deleted.'),
      );
    }
    final stats = state.statsFor(habit);
    final theme = Theme.of(context);
    final f = context.read<SettingsCubit>().formatters;
    final goal = habit.goalId == null
        ? null
        : context.read<GoalsCubit>().state.goals.where((g) => g.id == habit.goalId).firstOrNull;
    final history = (state.logs[habit.id] ?? const <String>{}).toList()..sort((a, b) => b.compareTo(a));
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(Routes.habitEdit(habit.id)),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => _menu(context, habit, v),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'archive', child: Text(habit.archived ? 'Restore' : 'Archive')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          Row(
            children: [
              IconBadge(iconKey: habit.iconKey, color: habit.color, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(habit.title, style: theme.textTheme.headlineSmall),
                    Text(habit.scheduleLabel, style: theme.textTheme.bodyMedium),
                    if (habit.reminderTime != null)
                      Text('Reminder at ${habit.reminder!.format(context)}', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (habit.description.isNotEmpty) ...[const SizedBox(height: 12), Text(habit.description)],
          if (goal != null) ...[
            const SizedBox(height: 12),
            ActionChip(
              avatar: const Icon(Icons.flag_outlined, size: 18),
              label: Text('Supports: ${goal.title}'),
              onPressed: () => context.push(Routes.goal(goal.id)),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              _Stat(label: 'Current streak', value: '${stats.currentStreak}'),
              _Stat(label: 'Longest', value: '${stats.longestStreak}'),
              _Stat(label: '30-day rate', value: '${(stats.completionRate() * 100).round()}%'),
              _Stat(label: 'Total', value: '${stats.totalCompletions}'),
            ],
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(DateFormat('MMMM yyyy').format(_month), style: theme.textTheme.titleMedium),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _month.isSameMonth(DateTime.now())
                          ? null
                          : () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
                    ),
                  ],
                ),
                HabitMonthCalendar(habit: habit, stats: stats, month: _month),
                Text('Tap a day to log or undo it', style: theme.textTheme.labelSmall),
              ],
            ),
          ),
          const SectionHeader('History'),
          if (history.isEmpty)
            const Text('No check-ins yet. Whenever you are ready.')
          else
            for (final day in history.take(30))
              ListTile(
                dense: true,
                leading: Icon(Icons.check_circle, color: habit.color),
                title: Text(f.date(parseDayKey(day))),
                subtitle: Text(DateFormat('EEEE').format(parseDayKey(day))),
              ),
        ],
      ),
    );
  }

  Future<void> _menu(BuildContext context, Habit habit, String action) async {
    final cubit = context.read<HabitsCubit>();
    if (action == 'archive') {
      final result = await cubit.setArchived(habit.id, !habit.archived);
      if (context.mounted) {
        AppFeedback.result(context, result, successMessage: habit.archived ? 'Habit restored' : 'Habit archived');
      }
      return;
    }
    final ok = await AppFeedback.confirm(
      context,
      title: 'Delete this habit?',
      message: '"${habit.title}" and all of its history will be removed. Archiving keeps the history.',
    );
    if (!ok || !context.mounted) return;
    final result = await cubit.delete(habit.id);
    if (context.mounted && AppFeedback.result(context, result, successMessage: 'Habit deleted')) context.pop();
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(value, style: theme.textTheme.headlineSmall),
          Text(label, textAlign: TextAlign.center, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
