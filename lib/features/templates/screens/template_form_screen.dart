import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilities/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/section_header.dart';
import '../../goals/cubit/categories_cubit.dart';
import '../../goals/models/goal_status.dart';
import '../cubit/templates_cubit.dart';
import '../models/goal_template.dart';

/// Create (unknown id) or edit a goal template.
class TemplateFormScreen extends StatefulWidget {
  const TemplateFormScreen({super.key, required this.templateId});
  final String templateId;

  @override
  State<TemplateFormScreen> createState() => _TemplateFormScreenState();
}

class _MilestoneRow {
  _MilestoneRow(String title, int? days)
    : title = TextEditingController(text: title),
      days = TextEditingController(text: days?.toString() ?? '');
  final TextEditingController title;
  final TextEditingController days;

  void dispose() {
    title.dispose();
    days.dispose();
  }
}

class _TemplateFormScreenState extends State<TemplateFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late GoalTemplate _template;
  late final _name = TextEditingController(text: _template.name);
  late final _title = TextEditingController(text: _template.title);
  late final _description = TextEditingController(text: _template.description);
  late final List<_MilestoneRow> _rows = [for (final m in _template.milestones) _MilestoneRow(m.title, m.offsetDays)];
  bool _isNew = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final existing = context.read<TemplatesCubit>().state.byId(widget.templateId);
    _isNew = existing == null;
    _template = existing ?? GoalTemplate(id: widget.templateId, name: '', title: '', createdAt: now, updatedAt: now);
  }

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    _description.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final milestones = [
      for (final r in _rows)
        if (r.title.text.trim().isNotEmpty)
          TemplateMilestone(title: r.title.text.trim(), offsetDays: int.tryParse(r.days.text.trim())),
    ];
    final result = await context.read<TemplatesCubit>().save(
      _template.copyWith(
        name: _name.text.trim(),
        title: _title.text.trim(),
        description: _description.text.trim(),
        milestones: milestones,
      ),
    );
    if (mounted && AppFeedback.result(context, result, successMessage: 'Template saved')) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoriesCubit>().state.categories;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New template' : 'Edit template'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: _save, child: const Text('Save')),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Template name'),
              validator: (v) => Validators.requiredText(v, field: 'Template name', max: 60),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Goal title'),
              validator: (v) => Validators.requiredText(v, field: 'Goal title'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: categories.any((c) => c.id == _template.categoryId) ? _template.categoryId : null,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem(value: null, child: Text('No category')),
                for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (id) => setState(() => _template = _template.copyWith(categoryId: () => id)),
            ),
            const SizedBox(height: 12),
            SegmentedButton<GoalPriority>(
              segments: [for (final p in GoalPriority.values) ButtonSegment(value: p, label: Text(p.label))],
              selected: {_template.priority},
              onSelectionChanged: (s) => setState(() => _template = _template.copyWith(priority: s.first)),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Icon'),
              children: [
                IconPicker(
                  selected: _template.iconKey,
                  onSelected: (k) => setState(() => _template = _template.copyWith(iconKey: k)),
                ),
              ],
            ),
            SectionHeader(
              'Milestones',
              actionLabel: 'Add',
              onAction: () => setState(() => _rows.add(_MilestoneRow('', null))),
            ),
            for (final r in _rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: r.title,
                        decoration: const InputDecoration(hintText: 'Milestone'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: r.days,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: 'Day #'),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => setState(() {
                        _rows.remove(r);
                        r.dispose();
                      }),
                    ),
                  ],
                ),
              ),
            const Text('"Day #" is how many days after the start date the milestone is due (optional).'),
          ],
        ),
      ),
    );
  }
}
