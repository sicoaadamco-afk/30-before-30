import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../cubit/categories_cubit.dart';
import '../cubit/goals_cubit.dart';
import '../models/goal.dart';

/// Shared goal actions (used by the list and the detail page).
class GoalActions {
  GoalActions._();

  static Future<void> showMenu(BuildContext context, Goal goal, {bool fromDetail = false}) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Duplicate'),
              onTap: () => Navigator.pop(context, 'duplicate'),
            ),
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: const Text('Change category'),
              onTap: () => Navigator.pop(context, 'category'),
            ),
            ListTile(
              leading: Icon(goal.archived ? Icons.unarchive_outlined : Icons.archive_outlined),
              title: Text(goal.archived ? 'Restore from archive' : 'Archive'),
              onTap: () => Navigator.pop(context, 'archive'),
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
              title: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    final cubit = context.read<GoalsCubit>();
    switch (action) {
      case 'edit':
        context.push(Routes.goalEdit(goal.id));
      case 'duplicate':
        final result = await cubit.duplicate(goal.id);
        if (context.mounted) AppFeedback.result(context, result, successMessage: 'Goal duplicated');
      case 'category':
        await changeCategory(context, goal);
      case 'archive':
        final result = await cubit.setArchived(goal.id, !goal.archived);
        if (!context.mounted) return;
        AppFeedback.result(context, result, successMessage: goal.archived ? 'Goal restored' : 'Goal archived');
        if (fromDetail && !goal.archived && result.isSuccess) context.pop();
      case 'delete':
        await delete(context, goal, popAfter: fromDetail);
    }
  }

  static Future<void> delete(BuildContext context, Goal goal, {bool popAfter = false}) async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Delete this goal?',
      message:
          '"${goal.title}" and its milestones will be removed permanently. '
          'Journal entries stay, but will no longer be linked. Consider archiving instead.',
    );
    if (!confirmed || !context.mounted) return;
    final result = await context.read<GoalsCubit>().delete(goal.id);
    if (!context.mounted) return;
    if (AppFeedback.result(context, result, successMessage: 'Goal deleted') && popAfter) context.pop();
  }

  static Future<void> changeCategory(BuildContext context, Goal goal) async {
    final categories = context.read<CategoriesCubit>().state.categories;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.block),
              title: const Text('No category'),
              trailing: goal.categoryId == null ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, ''),
            ),
            for (final c in categories)
              ListTile(
                leading: IconBadge(iconKey: c.iconKey, color: c.color, size: 34),
                title: Text(c.name),
                trailing: goal.categoryId == c.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, c.id),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !context.mounted) return;
    final result = await context.read<GoalsCubit>().setCategory(goal.id, selected.isEmpty ? null : selected);
    if (context.mounted) AppFeedback.result(context, result, successMessage: 'Category updated');
  }
}
