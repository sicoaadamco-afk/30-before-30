import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/routes.dart';
import '../../../core/utilities/view_status.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../journal/models/journal_entry.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../settings/models/app_settings.dart';
import '../cubit/categories_cubit.dart';
import '../cubit/goal_detail_cubit.dart';
import '../models/goal.dart';
import '../models/goal_status.dart';
import '../models/milestone.dart';
import '../widgets/goal_actions.dart';
import '../widgets/goal_sheets.dart';
import '../widgets/goal_widgets.dart';

class GoalDetailScreen extends StatelessWidget {
  const GoalDetailScreen({super.key, required this.goalId});
  final String goalId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GoalDetailCubit, GoalDetailState>(
      builder: (context, state) {
        final goal = state.goal;
        if (state.status == ViewStatus.failure || (state.status == ViewStatus.ready && goal == null)) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(message: state.error ?? 'This goal could not be found.'),
          );
        }
        if (goal == null) return Scaffold(appBar: AppBar(), body: const LoadingView());
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push(Routes.goalEdit(goal.id)),
              ),
              IconButton(tooltip: 'More', icon: const Icon(Icons.more_vert), onPressed: () => _moreMenu(context, goal)),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            children: [
              _Header(goal: goal),
              const SizedBox(height: 16),
              _Actions(goal: goal, hasMilestones: state.milestones.isNotEmpty),
              if (goal.hasMoneyTarget) ...[const SizedBox(height: 16), _MoneyCard(goal: goal)],
              const SizedBox(height: 8),
              _MilestonesSection(milestones: state.milestones),
              if (goal.reflection.isNotEmpty) ...[
                const SectionHeader('Reflection'),
                AppCard(
                  child: Text(
                    goal.reflection,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(fontFamily: 'Lora', fontStyle: FontStyle.italic),
                  ),
                ),
              ],
              if (goal.notes.isNotEmpty) ...[const SectionHeader('Notes'), AppCard(child: Text(goal.notes))],
              const SectionHeader('Photos'),
              PhotoStrip(
                photos: goal.photos,
                onChanged: (photos) async {
                  final result = await context.read<GoalDetailCubit>().updateGoal((g) => g.copyWith(photos: photos));
                  if (context.mounted) AppFeedback.result(context, result);
                },
              ),
              _ReflectionsSection(goal: goal),
            ],
          ),
        );
      },
    );
  }

  Future<void> _moreMenu(BuildContext context, Goal goal) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.dashboard_customize_outlined),
              title: const Text('Save as template'),
              subtitle: const Text('Reuse this goal and its milestones later'),
              onTap: () => Navigator.pop(context, 'template'),
            ),
            ListTile(
              leading: const Icon(Icons.tune),
              title: const Text('Duplicate, archive, delete…'),
              onTap: () => Navigator.pop(context, 'more'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    if (action == 'template') {
      final name = await AppFeedback.prompt(context, title: 'Template name', initial: goal.title);
      if (name == null || !context.mounted) return;
      final result = await context.read<GoalDetailCubit>().saveAsTemplate(name: name);
      if (context.mounted) AppFeedback.result(context, result, successMessage: 'Saved to Goal Templates');
    } else {
      await GoalActions.showMenu(context, goal, fromDetail: true);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.goal});
  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = goalColor(context, goal);
    final category = context.select<CategoriesCubit, String?>((c) => c.state.byId(goal.categoryId)?.name);
    final f = context.read<SettingsCubit>().formatters;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (goal.coverPhoto != null) ...[
          AspectRatio(aspectRatio: 16 / 9, child: AppImage(goal.coverPhoto!, radius: 20)),
          const SizedBox(height: 16),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (goal.coverPhoto == null) ...[
                    IconBadge(iconKey: goal.iconKey, color: color, size: 48),
                    const SizedBox(height: 12),
                  ],
                  Text(goal.title, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusChip(goal.status),
                      if (category != null) Text(category, style: theme.textTheme.labelMedium?.copyWith(color: color)),
                      Text('${goal.priority.label} priority', style: theme.textTheme.labelMedium),
                      if (goal.archived) const Chip(label: Text('Archived'), visualDensity: VisualDensity.compact),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ProgressRing(
              value: goal.progress / 100,
              size: 84,
              stroke: 8,
              color: color,
              child: Text('${goal.progress}%', style: theme.textTheme.titleMedium),
            ),
          ],
        ),
        if (goal.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(goal.description, style: theme.textTheme.bodyLarge),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            if (goal.startDate != null)
              _Meta(icon: Icons.play_arrow_outlined, text: 'Started ${f.date(goal.startDate)}'),
            if (goal.targetDate != null) _Meta(icon: Icons.flag_outlined, text: 'Target ${f.date(goal.targetDate)}'),
            if (goal.completedAt != null)
              _Meta(icon: Icons.check_circle_outline, text: 'Completed ${f.date(goal.completedAt)}'),
          ],
        ),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
      const SizedBox(width: 4),
      Text(text, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.goal, required this.hasMilestones});
  final Goal goal;
  final bool hasMilestones;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GoalDetailCubit>();
    final settings = context.watch<SettingsCubit>().state;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (!goal.isCompleted)
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Mark completed'),
            onPressed: () async {
              final input = await showCompleteSheet(context, goalTitle: goal.title, initial: goal.reflection);
              if (input == null || !context.mounted) return;
              final result = await cubit.complete(reflection: input.reflection, completedOn: input.completedOn);
              if (context.mounted) AppFeedback.result(context, result, successMessage: 'Added to your Memory Lane');
            },
          ),
        if (!goal.isCompleted && (!goal.autoProgress || !hasMilestones))
          OutlinedButton.icon(
            icon: const Icon(Icons.trending_up),
            label: const Text('Progress'),
            onPressed: () async {
              final value = await showProgressSheet(context, goal.progress);
              if (value == null || !context.mounted) return;
              final result = await cubit.setProgress(value);
              if (context.mounted) AppFeedback.result(context, result, successMessage: 'Progress updated');
            },
          ),
        PopupMenuButton<GoalStatus>(
          tooltip: 'Change status',
          onSelected: (status) async {
            final result = await cubit.setStatus(status);
            if (context.mounted) AppFeedback.result(context, result, successMessage: 'Status updated');
          },
          itemBuilder: (_) => [
            for (final s in GoalStatus.values)
              PopupMenuItem(value: s, enabled: s != goal.status, child: Text(settings.statusLabel(s))),
          ],
          child: IgnorePointer(
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Status'),
            ),
          ),
        ),
        if (settings.isEnabled(AppModule.journal))
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_note_outlined),
            label: const Text('Reflect'),
            onPressed: () => _reflect(context, goal),
          ),
      ],
    );
  }

  static Future<void> _reflect(BuildContext context, Goal goal) async {
    final prompt = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Pick a prompt, or write freely')),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Free writing'),
              onTap: () => Navigator.pop(context, ''),
            ),
            for (final p in AppConstants.reflectionPrompts)
              ListTile(
                leading: const Icon(Icons.lightbulb_outline),
                title: Text(p),
                onTap: () => Navigator.pop(context, p),
              ),
          ],
        ),
      ),
    );
    if (prompt == null || !context.mounted) return;
    context.push(Routes.entryForGoal(goal.id, prompt: prompt.isEmpty ? null : prompt));
  }
}

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.goal});
  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final f = context.read<SettingsCubit>().formatters;
    final current = goal.currentAmount ?? 0;
    final target = goal.targetAmount!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.savings_outlined),
              const SizedBox(width: 8),
              Text(f.money(current), style: Theme.of(context).textTheme.titleMedium),
              Text('  of ${f.money(target)}'),
            ],
          ),
          const SizedBox(height: 10),
          SoftProgressBar(value: current / target),
        ],
      ),
    );
  }
}

class _MilestonesSection extends StatelessWidget {
  const _MilestonesSection({required this.milestones});
  final List<Milestone> milestones;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GoalDetailCubit>();
    final done = milestones.where((m) => m.completed).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          milestones.isEmpty ? 'Milestones' : 'Milestones · $done of ${milestones.length}',
          actionLabel: 'Add',
          onAction: () => _edit(context, null),
        ),
        if (milestones.isEmpty)
          AppCard(
            onTap: () => _edit(context, null),
            child: const Row(
              children: [
                Icon(Icons.linear_scale),
                SizedBox(width: 12),
                Expanded(child: Text('Break this into smaller steps. Progress will follow along automatically.')),
              ],
            ),
          )
        else
          Card(
            child: ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: milestones.length,
              onReorderItem: cubit.reorderMilestones,
              itemBuilder: (context, i) => _MilestoneTile(
                key: ValueKey(milestones[i].id),
                milestone: milestones[i],
                index: i,
                onEdit: () => _edit(context, milestones[i]),
              ),
            ),
          ),
      ],
    );
  }

  static Future<void> _edit(BuildContext context, Milestone? existing) async {
    final input = await showMilestoneSheet(context, existing: existing);
    if (input == null || !context.mounted) return;
    final result = await context.read<GoalDetailCubit>().saveMilestone(
      id: existing?.id,
      title: input.title,
      description: input.description,
      targetDate: input.targetDate,
      notes: input.notes,
    );
    if (context.mounted) {
      AppFeedback.result(context, result, successMessage: existing == null ? 'Milestone added' : 'Milestone updated');
    }
  }
}

class _MilestoneTile extends StatelessWidget {
  const _MilestoneTile({super.key, required this.milestone, required this.index, required this.onEdit});
  final Milestone milestone;
  final int index;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final f = context.read<SettingsCubit>().formatters;
    final cubit = context.read<GoalDetailCubit>();
    final subtitle = [
      if (milestone.targetDate != null) f.date(milestone.targetDate),
      if (milestone.description.isNotEmpty) milestone.description,
      if (milestone.notes.isNotEmpty) milestone.notes,
    ].join(' · ');
    return Dismissible(
      key: ValueKey('dismiss-${milestone.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline, color: theme.colorScheme.onError),
      ),
      confirmDismiss: (_) =>
          AppFeedback.confirm(context, title: 'Delete milestone?', message: '"${milestone.title}" will be removed.'),
      onDismissed: (_) async {
        final result = await cubit.deleteMilestone(milestone.id);
        if (context.mounted) AppFeedback.result(context, result, successMessage: 'Milestone deleted');
      },
      child: ListTile(
        onTap: onEdit,
        leading: Checkbox(
          value: milestone.completed,
          onChanged: (_) async {
            final result = await cubit.toggleMilestone(milestone);
            if (context.mounted) AppFeedback.result(context, result);
          },
        ),
        title: Text(
          milestone.title,
          style: milestone.completed
              ? TextStyle(decoration: TextDecoration.lineThrough, color: theme.colorScheme.onSurfaceVariant)
              : null,
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: ReorderableDragStartListener(index: index, child: const Icon(Icons.drag_indicator)),
      ),
    );
  }
}

class _ReflectionsSection extends StatelessWidget {
  const _ReflectionsSection({required this.goal});
  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final entries = context.select<GoalDetailCubit, List<JournalEntry>>((c) => c.state.reflections);
    final f = context.read<SettingsCubit>().formatters;
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Journal reflections'),
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => context.push(Routes.entry(e.id)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.date(e.entryDate), style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(height: 4),
                  Text(e.displayTitle, style: Theme.of(context).textTheme.titleMedium),
                  if (e.body.isNotEmpty) Text(e.body, maxLines: 3, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
