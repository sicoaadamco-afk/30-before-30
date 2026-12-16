import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../goals/cubit/categories_cubit.dart';
import '../cubit/achievements_cubit.dart';
import '../models/achievement.dart';

class AchievementFormScreen extends StatefulWidget {
  const AchievementFormScreen({super.key, this.achievementId});
  final String? achievementId;

  @override
  State<AchievementFormScreen> createState() => _AchievementFormScreenState();
}

class _AchievementFormScreenState extends State<AchievementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late Achievement _item;
  late final _title = TextEditingController(text: _item.title);
  late final _description = TextEditingController(text: _item.description);
  late final _reflection = TextEditingController(text: _item.reflection);
  bool _saving = false;

  bool get _isEdit => widget.achievementId != null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _item =
        (_isEdit ? context.read<AchievementsCubit>().state.byId(widget.achievementId!) : null) ??
        Achievement(id: IdGenerator.next(), title: '', achievedOn: now, createdAt: now, updatedAt: now);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _reflection.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final result = await context.read<AchievementsCubit>().save(
      _item.copyWith(
        title: _title.text.trim(),
        description: _description.text.trim(),
        reflection: _reflection.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (AppFeedback.result(context, result, successMessage: 'Moment saved to Memory Lane')) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoriesCubit>().state.categories;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit moment' : 'Unplanned moment'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await AppFeedback.confirm(
                  context,
                  title: 'Delete this moment?',
                  message: 'This cannot be undone.',
                );
                if (!ok || !context.mounted) return;
                final result = await context.read<AchievementsCubit>().delete(_item.id);
                if (context.mounted && AppFeedback.result(context, result, successMessage: 'Moment deleted')) {
                  context.pop();
                }
              },
            ),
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
              decoration: const InputDecoration(
                labelText: 'What happened?',
                hintText: 'e.g. Spontaneous trip to Siargao',
              ),
              validator: (v) => Validators.requiredText(v, field: 'Title'),
            ),
            const SizedBox(height: 12),
            DateField(
              label: 'When',
              value: _item.achievedOn,
              lastDate: DateTime.now(),
              onChanged: (d) => setState(() => _item = _item.copyWith(achievedOn: d ?? DateTime.now())),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: categories.any((c) => c.id == _item.categoryId) ? _item.categoryId : null,
              decoration: const InputDecoration(labelText: 'Category (optional)'),
              items: [
                const DropdownMenuItem(value: null, child: Text('No category')),
                for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (id) => setState(() => _item = _item.copyWith(categoryId: () => id)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Details'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reflection,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Why it mattered', alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
            PhotoStrip(
              photos: _item.photos,
              onChanged: (p) => setState(() => _item = _item.copyWith(photos: p)),
            ),
          ],
        ),
      ),
    );
  }
}
