import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utilities/validators.dart';
import '../../../core/widgets/form_fields.dart';
import '../models/milestone.dart';

class MilestoneInput {
  const MilestoneInput({required this.title, this.description = '', this.targetDate, this.notes = ''});
  final String title;
  final String description;
  final DateTime? targetDate;
  final String notes;
}

/// Bottom sheet to add or edit a milestone.
Future<MilestoneInput?> showMilestoneSheet(BuildContext context, {Milestone? existing}) {
  return showModalBottomSheet<MilestoneInput>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _MilestoneSheet(existing: existing),
  );
}

class _MilestoneSheet extends StatefulWidget {
  const _MilestoneSheet({this.existing});
  final Milestone? existing;

  @override
  State<_MilestoneSheet> createState() => _MilestoneSheetState();
}

class _MilestoneSheetState extends State<_MilestoneSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _description = TextEditingController(text: widget.existing?.description);
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late DateTime? _date = widget.existing?.targetDate;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'New milestone' : 'Edit milestone',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              autofocus: widget.existing == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Milestone', hintText: 'e.g. January: finish book 1'),
              validator: (v) => Validators.requiredText(v, field: 'Milestone'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Description (optional)'),
            ),
            const SizedBox(height: 12),
            DateField(label: 'Target date (optional)', value: _date, onChanged: (d) => setState(() => _date = d)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                Navigator.pop(
                  context,
                  MilestoneInput(
                    title: _title.text.trim(),
                    description: _description.text.trim(),
                    targetDate: _date,
                    notes: _notes.text.trim(),
                  ),
                );
              },
              child: const Text('Save milestone'),
            ),
          ],
        ),
      ),
    );
  }
}

class CompletionInput {
  const CompletionInput(this.reflection, this.completedOn);
  final String reflection;
  final DateTime completedOn;
}

/// Celebratory sheet shown when marking a goal completed.
Future<CompletionInput?> showCompleteSheet(BuildContext context, {required String goalTitle, String initial = ''}) {
  return showModalBottomSheet<CompletionInput>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _CompleteSheet(goalTitle: goalTitle, initial: initial),
  );
}

class _CompleteSheet extends StatefulWidget {
  const _CompleteSheet({required this.goalTitle, required this.initial});
  final String goalTitle;
  final String initial;

  @override
  State<_CompleteSheet> createState() => _CompleteSheetState();
}

class _CompleteSheetState extends State<_CompleteSheet> {
  late final _reflection = TextEditingController(text: widget.initial);
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _reflection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.celebration_outlined, size: 44, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text('You did it', textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
            Text(widget.goalTitle, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            Text('Want to capture how it felt? (optional)', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final prompt in AppConstants.reflectionPrompts)
                  ActionChip(
                    label: Text(prompt),
                    onPressed: () {
                      final prefix = _reflection.text.trim().isEmpty ? '' : '${_reflection.text.trim()}\n\n';
                      _reflection.text = '$prefix$prompt\n';
                      _reflection.selection = TextSelection.collapsed(offset: _reflection.text.length);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reflection,
              minLines: 4,
              maxLines: 10,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Reflection / lessons learned', alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
            DateField(
              label: 'Completed on',
              icon: Icons.check_circle_outline,
              value: _date,
              lastDate: DateTime.now(),
              onChanged: (d) => setState(() => _date = d ?? DateTime.now()),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.check),
              onPressed: () => Navigator.pop(context, CompletionInput(_reflection.text, _date)),
              label: const Text('Mark as completed'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple slider sheet for manual progress.
Future<int?> showProgressSheet(BuildContext context, int current) {
  var value = current.toDouble();
  return showModalBottomSheet<int>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Update progress', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text('${value.round()}%', style: Theme.of(context).textTheme.displaySmall),
            Slider(
              value: value,
              max: 100,
              divisions: 20,
              label: '${value.round()}%',
              onChanged: (v) => setState(() => value = v),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: () => Navigator.pop(context, value.round()), child: const Text('Save')),
          ],
        ),
      ),
    ),
  );
}
