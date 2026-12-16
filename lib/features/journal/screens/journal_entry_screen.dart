import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../goals/cubit/goals_cubit.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/journal_cubit.dart';
import '../models/journal_entry.dart';
import 'journal_screen.dart';

/// Read view of a journal entry.
class JournalEntryScreen extends StatelessWidget {
  const JournalEntryScreen({super.key, required this.entryId});
  final String entryId;

  @override
  Widget build(BuildContext context) {
    final e = context.select<JournalCubit, JournalEntry?>((c) => c.state.entries.byId(entryId));
    final theme = Theme.of(context);
    if (e == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.auto_stories_outlined,
          title: 'Entry not found',
          message: 'It may have been deleted.',
        ),
      );
    }
    final f = context.read<SettingsCubit>().formatters;
    final goal = e.goalId == null
        ? null
        : context.read<GoalsCubit>().state.goals.where((g) => g.id == e.goalId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(Routes.entryEdit(e.id)),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await AppFeedback.confirm(
                context,
                title: 'Delete this entry?',
                message: 'This cannot be undone.',
              );
              if (!ok || !context.mounted) return;
              final result = await context.read<JournalCubit>().delete(e.id);
              if (context.mounted && AppFeedback.result(context, result, successMessage: 'Entry deleted')) {
                context.pop();
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          Text(
            f.dateTime(e.entryDate),
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(e.displayTitle, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (e.mood != null)
                Chip(avatar: Icon(e.mood!.icon, size: 18), label: Text('Feeling ${e.mood!.label.toLowerCase()}')),
              if (goal != null)
                ActionChip(
                  avatar: const Icon(Icons.flag_outlined, size: 18),
                  label: Text(goal.title),
                  onPressed: () => context.push(Routes.goal(goal.id)),
                ),
            ],
          ),
          if (e.prompt != null && e.prompt!.isNotEmpty && e.title.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppCard(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              child: Text(e.prompt!, style: theme.textTheme.titleMedium?.copyWith(fontStyle: FontStyle.italic)),
            ),
          ],
          const SizedBox(height: 16),
          SelectableText(e.body, style: theme.textTheme.bodyLarge?.copyWith(height: 1.7)),
          const SizedBox(height: 20),
          PhotoStrip(photos: e.photos, size: 140),
        ],
      ),
    );
  }
}
