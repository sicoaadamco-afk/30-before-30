import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utilities/date_x.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_header.dart';
import '../../goals/models/goal.dart';
import '../../goals/models/goal_status.dart';
import '../../goals/widgets/goal_widgets.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/dashboard_cubit.dart';
import '../cubit/dashboard_state.dart';

class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.state});
  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slots = state.total > AppConstants.goalSlots ? state.total : AppConstants.goalSlots;
    final settings = context.watch<SettingsCubit>().state;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          ProgressRing(
            value: state.averageProgress,
            size: 112,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${(state.averageProgress * 100).round()}%', style: theme.textTheme.headlineSmall),
                Text('overall', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: theme.textTheme.bodyMedium,
                    children: [
                      TextSpan(text: '${state.completed}', style: theme.textTheme.headlineMedium),
                      TextSpan(text: ' of $slots lived', style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _CountRow(
                  color: GoalStatus.inProgress.color,
                  label: settings.statusLabel(GoalStatus.inProgress),
                  value: state.inProgress,
                ),
                _CountRow(
                  color: GoalStatus.notStarted.color,
                  label: settings.statusLabel(GoalStatus.notStarted),
                  value: state.notStarted,
                ),
                if (state.onHold > 0)
                  _CountRow(
                    color: GoalStatus.onHold.color,
                    label: settings.statusLabel(GoalStatus.onHold),
                    value: state.onHold,
                  ),
                if (state.unplannedCount > 0)
                  _CountRow(color: const Color(0xFFC08C84), label: 'Unplanned wins', value: state.unplannedCount),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.color, required this.label, required this.value});
  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Text('$value', style: Theme.of(context).textTheme.labelLarge),
      ],
    ),
  );
}

class CountdownCard extends StatelessWidget {
  const CountdownCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final birthday = context.select<SettingsCubit, DateTime?>((c) => c.state.birthday);
    if (birthday == null) {
      return AppCard(
        onTap: () => _pickBirthday(context),
        child: Row(
          children: [
            const IconBadge(iconKey: 'celebration', color: AppColors.inProgress),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('When is your birthday?', style: theme.textTheme.titleMedium),
                  Text('Add it to see your countdown to 30. Totally optional.', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      );
    }
    final today = DateTime.now().dateOnly;
    final thirty = birthdayAtAge(birthday, AppConstants.milestoneAge);
    final twenty = birthdayAtAge(birthday, 20);
    final remaining = daysBetween(today, thirty);
    final span = daysBetween(twenty, thirty);
    final elapsed = (daysBetween(twenty, today) / span).clamp(0.0, 1.0);

    if (remaining <= 0) {
      return AppCard(
        onTap: () => context.push(Routes.memoryLane),
        child: Row(
          children: [
            const IconBadge(iconKey: 'trophy', color: AppColors.completed),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Welcome to your thirties', style: theme.textTheme.titleMedium),
                  Text('Take a walk down Memory Lane and see how you lived.', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      );
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$remaining', style: theme.textTheme.displaySmall),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(remaining == 1 ? 'day until 30' : 'days until 30', style: theme.textTheme.bodyLarge),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Plenty of time to savor. ${(remaining / 7).floor()} weekends, give or take.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          SoftProgressBar(value: elapsed, height: 6),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('20', style: theme.textTheme.labelSmall),
              const Spacer(),
              Text(
                'your twenties',
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const Spacer(),
              Text('30', style: theme.textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }

  static Future<void> _pickBirthday(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(now.year - 60),
      lastDate: now,
      helpText: 'Your birthday',
    );
    if (picked != null && context.mounted) {
      await context.read<SettingsCubit>().update((s) => s.copyWith(birthday: () => picked));
    }
  }
}

/// The 30-slot visual tracker.
class GoalTrackerGrid extends StatelessWidget {
  const GoalTrackerGrid({super.key, required this.goals});
  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slots = goals.length > AppConstants.goalSlots ? goals.length : AppConstants.goalSlots;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('My 30', style: theme.textTheme.titleMedium),
              const Spacer(),
              Text(
                'tap a circle',
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const columns = 6;
              const spacing = 10.0;
              final size = (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (var i = 0; i < slots; i++)
                    SizedBox(
                      width: size,
                      height: size,
                      child: i < goals.length ? _GoalDot(goal: goals[i], index: i) : _EmptyDot(index: i),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GoalDot extends StatelessWidget {
  const _GoalDot({required this.goal, required this.index});
  final Goal goal;
  final int index;

  @override
  Widget build(BuildContext context) {
    final color = goalColor(context, goal);
    return Tooltip(
      message: goal.title,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => context.push(Routes.goal(goal.id)),
        child: goal.isCompleted
            ? AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: Colors.white),
              )
            : LayoutBuilder(
                builder: (context, c) => ProgressRing(
                  value: goal.progress / 100,
                  size: c.maxWidth,
                  stroke: 4,
                  color: goal.status == GoalStatus.onHold ? GoalStatus.onHold.color : color,
                  child: Text('${index + 1}', style: Theme.of(context).textTheme.labelMedium),
                ),
              ),
      ),
    );
  }
}

class _EmptyDot extends StatelessWidget {
  const _EmptyDot({required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => context.push(Routes.goalNew),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: scheme.outlineVariant, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text('${index + 1}', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.outline)),
      ),
    );
  }
}

class MotivationCard extends StatelessWidget {
  const MotivationCard({super.key});

  static String messageFor(DateTime date) {
    final dayOfYear = date.difference(DateTime(date.year)).inDays;
    return AppConstants.motivationalMessages[dayOfYear % AppConstants.motivationalMessages.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      color: theme.colorScheme.primary.withValues(alpha: 0.1),
      child: Row(
        children: [
          Icon(Icons.format_quote_rounded, color: theme.colorScheme.primary, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              messageFor(DateTime.now()),
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: 'Lora',
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HabitsTodayCard extends StatelessWidget {
  const HabitsTodayCard({super.key, required this.items});
  final List<HabitToday> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('Today\'s habits', actionLabel: 'All habits', onAction: () => context.push(Routes.habits)),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: items.isEmpty
              ? ListTile(
                  leading: const Icon(Icons.add_task_outlined),
                  title: const Text('No habits for today'),
                  subtitle: const Text('Small routines can support your bigger goals.'),
                  onTap: () => context.push(Routes.habitNew),
                )
              : Column(
                  children: [
                    for (final item in items)
                      CheckboxListTile(
                        value: item.done,
                        onChanged: (_) async {
                          final result = await context.read<DashboardCubit>().toggleHabitToday(item);
                          if (context.mounted) AppFeedback.result(context, result);
                        },
                        secondary: IconBadge(iconKey: item.habit.iconKey, color: item.habit.color, size: 36),
                        title: Text(
                          item.habit.title,
                          style: item.done ? TextStyle(color: theme.colorScheme.onSurfaceVariant) : null,
                        ),
                        subtitle: item.streak > 0 ? Text('${item.streak} streak') : null,
                        controlAffinity: ListTileControlAffinity.trailing,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class UpcomingCard extends StatelessWidget {
  const UpcomingCard({super.key, required this.items});
  final List<UpcomingItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatters = context.read<SettingsCubit>().formatters;
    final today = DateTime.now().dateOnly;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Coming up'),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: items.isEmpty
              ? const ListTile(
                  leading: Icon(Icons.wb_sunny_outlined),
                  title: Text('Nothing scheduled soon'),
                  subtitle: Text('An open calendar is a gift too.'),
                )
              : Column(
                  children: [
                    for (final item in items)
                      ListTile(
                        leading: Icon(
                          item.isMilestone ? Icons.linear_scale : Icons.flag_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(formatters.date(item.date)),
                        trailing: Text(_relative(daysBetween(today, item.date)), style: theme.textTheme.labelMedium),
                        onTap: () => context.push(Routes.goal(item.goalId)),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  static String _relative(int days) => switch (days) {
    0 => 'Today',
    1 => 'Tomorrow',
    < 14 => 'in $days days',
    _ => 'in ${(days / 7).round()} wks',
  };
}

class RecentCard extends StatelessWidget {
  const RecentCard({super.key, required this.goals});
  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('Recently updated', actionLabel: 'See all', onAction: () => context.go(Routes.goals)),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final goal in goals)
                ListTile(
                  leading: Icon(goal.status.icon, color: goal.status.color),
                  title: Text(goal.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: SoftProgressBar(value: goal.progress / 100, height: 4, color: goalColor(context, goal)),
                  trailing: Text('${goal.progress}%'),
                  onTap: () => context.push(Routes.goal(goal.id)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
