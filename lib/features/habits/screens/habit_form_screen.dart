import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/section_header.dart';
import '../../goals/cubit/goals_cubit.dart';
import '../cubit/habits_cubit.dart';
import '../models/habit.dart';

class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({super.key, this.habitId});
  final String? habitId;

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late Habit _habit;
  late final TextEditingController _title;
  late final TextEditingController _description;
  bool _saving = false;

  static const _weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final existing = widget.habitId == null ? null : context.read<HabitsCubit>().state.byId(widget.habitId!);
    _habit =
        existing ??
        Habit(id: IdGenerator.next(), title: '', color: ColorChoice.palette.first, createdAt: now, updatedAt: now);
    _title = TextEditingController(text: _habit.title);
    _description = TextEditingController(text: _habit.description);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _update(Habit Function(Habit h) change) => setState(() => _habit = change(_habit));

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final result = await context.read<HabitsCubit>().save(
      _habit.copyWith(title: _title.text.trim(), description: _description.text.trim()),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (AppFeedback.result(
      context,
      result,
      successMessage: widget.habitId == null ? 'Habit created' : 'Habit updated',
    )) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalsCubit>().state.active;
    final reminder = _habit.reminder;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habitId == null ? 'New habit' : 'Edit habit'),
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
              autofocus: widget.habitId == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Habit', hintText: 'e.g. Read for 20 minutes'),
              validator: (v) => Validators.requiredText(v, field: 'Habit name', max: 80),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'A gentle note to yourself (optional)'),
            ),
            const SectionHeader('Schedule'),
            SegmentedButton<HabitFrequency>(
              segments: [for (final f in HabitFrequency.values) ButtonSegment(value: f, label: Text(f.label))],
              selected: {_habit.frequency},
              onSelectionChanged: (s) => _update((h) => h.copyWith(frequency: s.first)),
            ),
            const SizedBox(height: 12),
            if (_habit.frequency == HabitFrequency.daily) ...[
              const Text('On these days (none selected = every day)'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      label: Text(_weekdayNames[d - 1]),
                      selected: _habit.weekdays.contains(d),
                      onSelected: (selected) => _update((h) {
                        final days = {...h.weekdays};
                        selected ? days.add(d) : days.remove(d);
                        return h.copyWith(weekdays: days.toList()..sort());
                      }),
                    ),
                ],
              ),
            ] else
              Row(
                children: [
                  Expanded(child: Text('Times per ${_habit.frequency.unit}: ${_habit.targetCount}')),
                  IconButton.outlined(
                    icon: const Icon(Icons.remove),
                    onPressed: _habit.targetCount <= 1
                        ? null
                        : () => _update((h) => h.copyWith(targetCount: h.targetCount - 1)),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    icon: const Icon(Icons.add),
                    onPressed: _habit.targetCount >= 31
                        ? null
                        : () => _update((h) => h.copyWith(targetCount: h.targetCount + 1)),
                  ),
                ],
              ),
            const SectionHeader('Reminder'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Remind me'),
              subtitle: Text(
                reminder == null ? 'Off' : 'At ${reminder.format(context)} (enable reminders in Settings)',
              ),
              value: reminder != null,
              onChanged: (on) async {
                if (!on) return _update((h) => h.copyWith(reminderTime: () => null));
                final picked = await showTimePicker(
                  context: context,
                  initialTime: const TimeOfDay(hour: 20, minute: 0),
                );
                if (picked != null) {
                  final value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  _update((h) => h.copyWith(reminderTime: () => value));
                }
              },
            ),
            const SectionHeader('Link to a goal (optional)'),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: goals.any((g) => g.id == _habit.goalId) ? _habit.goalId : null,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.flag_outlined)),
              items: [
                const DropdownMenuItem(value: null, child: Text('Independent habit')),
                for (final g in goals)
                  DropdownMenuItem(
                    value: g.id,
                    child: Text(g.title, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) => _update((h) => h.copyWith(goalId: () => id)),
            ),
            const SectionHeader('Look'),
            ColorChoice(
              selected: _habit.color,
              onSelected: (c) => _update((h) => h.copyWith(color: c)),
            ),
            const SizedBox(height: 16),
            IconPicker(
              selected: _habit.iconKey,
              color: _habit.color,
              onSelected: (k) => _update((h) => h.copyWith(iconKey: k)),
            ),
          ],
        ),
      ),
    );
  }
}
