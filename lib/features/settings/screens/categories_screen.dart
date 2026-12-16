import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilities/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/state_views.dart';
import '../../goals/cubit/categories_cubit.dart';
import '../../goals/cubit/goals_cubit.dart';
import '../../goals/models/category.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CategoriesCubit>().state;
    final goals = context.watch<GoalsCubit>().state.goals;
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, null),
        icon: const Icon(Icons.add),
        label: const Text('New category'),
      ),
      body: state.categories.isEmpty
          ? EmptyState(
              icon: Icons.category_outlined,
              title: 'No categories',
              message: 'Group your goals in a way that makes sense to you.',
              actionLabel: 'Create one',
              onAction: () => _edit(context, null),
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.only(bottom: 100),
              itemCount: state.categories.length,
              onReorderItem: context.read<CategoriesCubit>().reorder,
              itemBuilder: (context, i) {
                final c = state.categories[i];
                final count = goals.where((g) => g.categoryId == c.id).length;
                return ListTile(
                  key: ValueKey(c.id),
                  leading: IconBadge(iconKey: c.iconKey, color: c.color),
                  title: Text(c.name),
                  subtitle: Text('$count ${count == 1 ? 'goal' : 'goals'}'),
                  onTap: () => _edit(context, c),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(context, c, count),
                      ),
                      ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Future<void> _delete(BuildContext context, Category c, int count) async {
    final ok = await AppFeedback.confirm(
      context,
      title: 'Delete "${c.name}"?',
      message: count == 0
          ? 'This category is not used by any goal.'
          : 'Its $count goals will be kept and become uncategorised.',
    );
    if (!ok || !context.mounted) return;
    final result = await context.read<CategoriesCubit>().delete(c.id);
    if (context.mounted) AppFeedback.result(context, result, successMessage: 'Category deleted');
  }

  Future<void> _edit(BuildContext context, Category? existing) async {
    final cubit = context.read<CategoriesCubit>();
    final name = TextEditingController(text: existing?.name);
    var icon = existing?.iconKey ?? 'star';
    var color = existing?.color ?? ColorChoice.palette.first;
    final formKey = GlobalKey<FormState>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'New category' : 'Edit category',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: name,
                    autofocus: existing == null,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Name',
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(8),
                        child: IconBadge(iconKey: icon, color: color, size: 28),
                      ),
                    ),
                    validator: (v) => Validators.requiredText(v, field: 'Category name', max: 40),
                  ),
                  const SizedBox(height: 16),
                  ColorChoice(selected: color, onSelected: (c) => setState(() => color = c)),
                  const SizedBox(height: 16),
                  IconPicker(selected: icon, color: color, onSelected: (k) => setState(() => icon = k)),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      if (formKey.currentState?.validate() ?? false) Navigator.pop(context, true);
                    },
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (saved == true && context.mounted) {
      final result = existing == null
          ? await cubit.create(name: name.text, iconKey: icon, color: color)
          : await cubit.save(existing.copyWith(name: name.text, iconKey: icon, color: color));
      if (context.mounted) {
        AppFeedback.result(context, result, successMessage: existing == null ? 'Category created' : 'Category updated');
      }
    }
    name.dispose();
  }
}
