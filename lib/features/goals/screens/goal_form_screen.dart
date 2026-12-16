import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../../core/widgets/section_header.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../templates/cubit/templates_cubit.dart';
import '../cubit/categories_cubit.dart';
import '../cubit/goals_cubit.dart';
import '../models/goal.dart';
import '../models/goal_status.dart';

/// Create or edit a goal. Form fields are ephemeral UI state; saving goes
/// through [GoalsCubit] which validates via the repository.
class GoalFormScreen extends StatefulWidget {
  const GoalFormScreen({super.key, this.goalId, this.templateId});

  final String? goalId;
  final String? templateId;

  @override
  State<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends State<GoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _notes;
  late final TextEditingController _target;
  late final TextEditingController _current;
  late Goal _goal;
  bool _saving = false;

  bool get _isEdit => widget.goalId != null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final existing = _isEdit
        ? context.read<GoalsCubit>().state.goals.where((g) => g.id == widget.goalId).firstOrNull
        : null;
    final template = widget.templateId == null ? null : context.read<TemplatesCubit>().state.byId(widget.templateId!);
    _goal =
        existing ??
        Goal(
          id: IdGenerator.next(),
          title: template?.title ?? '',
          description: template?.description ?? '',
          categoryId: template?.categoryId,
          iconKey: template?.iconKey ?? 'flag',
          priority: template?.priority ?? GoalPriority.medium,
          startDate: DateTime(now.year, now.month, now.day),
          createdAt: now,
          updatedAt: now,
        );
    _title = TextEditingController(text: _goal.title);
    _description = TextEditingController(text: _goal.description);
    _notes = TextEditingController(text: _goal.notes);
    _target = TextEditingController(text: _goal.targetAmount?.toStringAsFixed(0) ?? '');
    _current = TextEditingController(text: _goal.currentAmount?.toStringAsFixed(0) ?? '');
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _notes, _target, _current]) {
      c.dispose();
    }
    super.dispose();
  }

  void _update(Goal Function(Goal g) change) => setState(() => _goal = change(_goal));

  double? _amount(TextEditingController c) {
    final text = c.text.trim().replaceAll(',', '');
    return text.isEmpty ? null : double.tryParse(text);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    var goal = _goal.copyWith(
      title: _title.text.trim(),
      description: _description.text.trim(),
      notes: _notes.text.trim(),
      targetAmount: () => _amount(_target),
      currentAmount: () => _amount(_current),
    );
    if (goal.status == GoalStatus.completed && goal.completedAt == null) {
      goal = goal.copyWith(completedAt: () => DateTime.now(), progress: 100);
    }
    if (goal.status != GoalStatus.completed) goal = goal.copyWith(completedAt: () => null);

    Result<Goal> result;
    final templateId = widget.templateId;
    if (!_isEdit && templateId != null) {
      final created = await context.read<TemplatesCubit>().createGoal(templateId, startDate: goal.startDate);
      if (!mounted) return;
      result = switch (created) {
        Success(:final value) => await context.read<GoalsCubit>().save(
          goal.copyWith(id: value.id, createdAt: value.createdAt),
        ),
        Failure(:final message) => Failure(message),
      };
    } else {
      result = await context.read<GoalsCubit>().save(goal);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (AppFeedback.result(context, result, successMessage: _isEdit ? 'Goal updated' : 'Goal added')) {
      if (_isEdit) {
        context.pop();
      } else if (result case Success(:final value)) {
        context.pushReplacement(Routes.goal(value.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoriesCubit>().state.categories;
    final settings = context.watch<SettingsCubit>().state;
    final formatters = context.read<SettingsCubit>().formatters;
    final color =
        context.read<CategoriesCubit>().state.byId(_goal.categoryId)?.color ?? Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit goal' : 'New goal'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: _saving ? null : _save, child: const Text('Save')),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            TextFormField(
              controller: _title,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What do you want to do?', hintText: 'e.g. Learn to swim'),
              validator: (v) => Validators.requiredText(v, field: 'Title'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Why it matters to you (optional)'),
            ),
            const SectionHeader('Category & look'),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: categories.any((c) => c.id == _goal.categoryId) ? _goal.categoryId : null,
              decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined)),
              items: [
                const DropdownMenuItem(value: null, child: Text('No category')),
                for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (id) => _update((g) => g.copyWith(categoryId: () => id)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (_goal.coverPhoto != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: AppImage(_goal.coverPhoto!, width: 72, height: 72),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: IconBadge(iconKey: _goal.iconKey, color: color, size: 72),
                  ),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.image_outlined),
                        label: Text(_goal.coverPhoto == null ? 'Cover photo' : 'Change photo'),
                        onPressed: () async {
                          final picked = await pickPhotos(context, multiple: false);
                          if (picked.isNotEmpty) _update((g) => g.copyWith(coverPhoto: () => picked.first));
                        },
                      ),
                      if (_goal.coverPhoto != null)
                        TextButton(
                          onPressed: () => _update((g) => g.copyWith(coverPhoto: () => null)),
                          child: const Text('Use icon instead'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Choose an icon'),
              children: [
                IconPicker(
                  selected: _goal.iconKey,
                  color: color,
                  onSelected: (k) => _update((g) => g.copyWith(iconKey: k)),
                ),
              ],
            ),
            const SectionHeader('Timing'),
            Column(
              children: [
                DateField(
                  label: 'Start',
                  value: _goal.startDate,
                  onChanged: (d) => _update((g) => g.copyWith(startDate: () => d)),
                ),
                const SizedBox(height: 12),
                DateField(
                  label: 'Target (optional)',
                  icon: Icons.flag_outlined,
                  value: _goal.targetDate,
                  onChanged: (d) => _update((g) => g.copyWith(targetDate: () => d)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Priority', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<GoalPriority>(
              segments: [for (final p in GoalPriority.values) ButtonSegment(value: p, label: Text(p.label))],
              selected: {_goal.priority},
              onSelectionChanged: (s) => _update((g) => g.copyWith(priority: s.first)),
            ),
            const SectionHeader('Progress'),
            DropdownButtonFormField<GoalStatus>(
              isExpanded: true,
              initialValue: _goal.status,
              decoration: const InputDecoration(labelText: 'Status', prefixIcon: Icon(Icons.timelapse_outlined)),
              items: [
                for (final s in GoalStatus.values) DropdownMenuItem(value: s, child: Text(settings.statusLabel(s))),
              ],
              onChanged: (s) => _update((g) => g.copyWith(status: s)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Calculate progress from milestones'),
              subtitle: const Text('When a goal has milestones, progress follows them.'),
              value: _goal.autoProgress,
              onChanged: (v) => _update((g) => g.copyWith(autoProgress: v)),
            ),
            if (!_goal.autoProgress) ...[
              Text('Progress: ${_goal.progress}%'),
              Slider(
                value: _goal.progress.toDouble(),
                max: 100,
                divisions: 20,
                label: '${_goal.progress}%',
                onChanged: (v) => _update((g) => g.copyWith(progress: v.round())),
              ),
            ],
            if (_goal.status == GoalStatus.completed)
              DateField(
                label: 'Completed on',
                icon: Icons.check_circle_outline,
                value: _goal.completedAt,
                lastDate: DateTime.now(),
                onChanged: (d) => _update((g) => g.copyWith(completedAt: () => d)),
              ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              initiallyExpanded: _goal.hasMoneyTarget,
              title: const Text('Money target (optional)'),
              subtitle: Text('For savings or financial goals, in ${settings.currencyCode}'),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _current,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Saved so far'),
                        validator: Validators.optionalNumber,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _target,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Target', hintText: formatters.money(50000)),
                        validator: Validators.optionalNumber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
            const SectionHeader('Notes & photos'),
            TextFormField(
              controller: _notes,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Personal notes', alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
            PhotoStrip(
              photos: _goal.photos,
              onChanged: (p) => _update((g) => g.copyWith(photos: p)),
            ),
          ],
        ),
      ),
    );
  }
}
