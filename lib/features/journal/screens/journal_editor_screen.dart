import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../goals/cubit/goals_cubit.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/journal_cubit.dart';
import '../models/journal_entry.dart';
import 'journal_screen.dart';

/// Create or edit a journal entry (daily entry or goal reflection).
class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({super.key, this.entryId, this.goalId, this.prompt});

  final String? entryId;
  final String? goalId;
  final String? prompt;

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  late JournalEntry _entry;
  late final TextEditingController _title;
  late final TextEditingController _body;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final existing = widget.entryId == null ? null : context.read<JournalCubit>().state.entries.byId(widget.entryId!);
    _entry =
        existing ??
        JournalEntry(
          id: IdGenerator.next(),
          goalId: widget.goalId,
          prompt: widget.prompt,
          entryDate: now,
          createdAt: now,
          updatedAt: now,
        );
    _title = TextEditingController(text: _entry.title);
    _body = TextEditingController(text: _entry.body);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _entry.entryDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_entry.entryDate));
    final t = time ?? TimeOfDay.fromDateTime(_entry.entryDate);
    setState(() => _entry = _entry.copyWith(entryDate: DateTime(date.year, date.month, date.day, t.hour, t.minute)));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await context.read<JournalCubit>().save(
      _entry.copyWith(title: _title.text.trim(), body: _body.text.trim()),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (AppFeedback.result(context, result, successMessage: 'Saved to your journal')) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final f = context.read<SettingsCubit>().formatters;
    final goals = context.watch<GoalsCubit>().state.active;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entryId == null ? 'New entry' : 'Edit entry'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: _saving ? null : _save, child: const Text('Save')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          ActionChip(
            avatar: const Icon(Icons.schedule, size: 18),
            label: Text(f.dateTime(_entry.entryDate)),
            onPressed: _pickDateTime,
          ),
          const SizedBox(height: 12),
          Text('How are you feeling?', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          MoodPicker(
            selected: _entry.mood,
            onChanged: (m) => setState(() => _entry = _entry.copyWith(mood: () => m)),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: goals.any((g) => g.id == _entry.goalId) ? _entry.goalId : null,
            decoration: const InputDecoration(
              labelText: 'Link to a goal (optional)',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Daily entry (no goal)')),
              for (final g in goals)
                DropdownMenuItem(
                  value: g.id,
                  child: Text(g.title, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => setState(() => _entry = _entry.copyWith(goalId: () => id)),
          ),
          const SizedBox(height: 16),
          Text('Need a prompt?', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in AppConstants.reflectionPrompts)
                ChoiceChip(
                  label: Text(p),
                  selected: _entry.prompt == p,
                  onSelected: (selected) => setState(() => _entry = _entry.copyWith(prompt: () => selected ? p : null)),
                ),
            ],
          ),
          if (_entry.prompt != null) ...[
            const SizedBox(height: 12),
            Text(_entry.prompt!, style: theme.textTheme.titleLarge?.copyWith(fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.titleLarge,
            decoration: const InputDecoration(
              hintText: 'Title (optional)',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
            ),
          ),
          TextField(
            controller: _body,
            autofocus: widget.entryId == null,
            minLines: 8,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.7),
            decoration: const InputDecoration(
              hintText: 'Write freely…',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          const SizedBox(height: 12),
          PhotoStrip(
            photos: _entry.photos,
            onChanged: (p) => setState(() => _entry = _entry.copyWith(photos: p)),
          ),
        ],
      ),
    );
  }
}
