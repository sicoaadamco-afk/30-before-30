import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/section_header.dart';
import '../../goals/cubit/categories_cubit.dart';
import '../cubit/templates_cubit.dart';
import '../models/goal_template.dart';
import '../models/starter_templates.dart';

class TemplatesScreen extends StatelessWidget {
  const TemplatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TemplatesCubit>().state;
    return Scaffold(
      appBar: AppBar(title: const Text('Goal templates')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.templateEdit(IdGenerator.next())),
        icon: const Icon(Icons.add),
        label: const Text('New template'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          const Text('Save goal formats you like and reuse them. Tip: on any goal, use "Save as template".'),
          const SectionHeader('My templates'),
          if (state.templates.isEmpty)
            const Text('No templates yet.')
          else
            for (final t in state.templates) ...[_TemplateCard(template: t), const SizedBox(height: 10)],
          const SectionHeader('Starter ideas'),
          for (final s in starterTemplates)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: IconBadge(iconKey: s.iconKey, color: Theme.of(context).colorScheme.primary),
              title: Text(s.name),
              subtitle: Text('${s.milestones.length} milestones'),
              trailing: IconButton(
                tooltip: 'Add to my templates',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _addStarter(context, s),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addStarter(BuildContext context, StarterTemplate s) async {
    final categories = context.read<CategoriesCubit>().state.categories;
    final category = categories.where((c) => c.name == s.categoryName).firstOrNull;
    final now = DateTime.now();
    final result = await context.read<TemplatesCubit>().save(
      GoalTemplate(
        id: IdGenerator.next(),
        name: s.name,
        title: s.title,
        description: s.description,
        categoryId: category?.id,
        iconKey: s.iconKey,
        priority: s.priority,
        milestones: s.milestones,
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (context.mounted) AppFeedback.result(context, result, successMessage: 'Added to your templates');
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template});
  final GoalTemplate template;

  @override
  Widget build(BuildContext context) {
    final color =
        context.select<CategoriesCubit, Color?>((c) => c.state.byId(template.categoryId)?.color) ??
        Theme.of(context).colorScheme.primary;
    return AppCard(
      child: Row(
        children: [
          IconBadge(iconKey: template.iconKey, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(template.name, style: Theme.of(context).textTheme.titleMedium),
                Text('${template.milestones.length} milestones', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          FilledButton.tonal(
            onPressed: () => context.push(Routes.goalFromTemplate(template.id)),
            child: const Text('Use'),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'edit') {
                context.push(Routes.templateEdit(template.id));
                return;
              }
              final ok = await AppFeedback.confirm(
                context,
                title: 'Delete template?',
                message: 'Goals created from it are not affected.',
              );
              if (!ok || !context.mounted) return;
              final result = await context.read<TemplatesCubit>().delete(template.id);
              if (context.mounted) AppFeedback.result(context, result, successMessage: 'Template deleted');
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
