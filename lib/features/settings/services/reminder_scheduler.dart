import '../../../core/services/reminder_service.dart';
import '../../goals/models/goal_status.dart';
import '../../goals/repository/goal_repository.dart';
import '../../habits/models/habit.dart';
import '../../habits/repository/habit_repository.dart';
import '../models/app_settings.dart';
import '../repository/settings_repository.dart';

/// Turns settings, habits and goals into a list of reminders and hands them
/// to the [ReminderService]. Called whenever any of those change.
class ReminderScheduler {
  ReminderScheduler(this._service, this._settings, this._habits, this._goals, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final ReminderService _service;
  final SettingsRepository _settings;
  final HabitRepository _habits;
  final GoalRepository _goals;
  final DateTime Function() _now;

  Future<List<ReminderRequest>> build() async {
    final settings = _settings.load();
    if (!settings.remindersEnabled) return const [];
    final reminders = <ReminderRequest>[];

    final journal = settings.journalReminder;
    if (journal != null && settings.isEnabled(AppModule.journal)) {
      final parts = journal.split(':');
      reminders.add(
        ReminderRequest(
          key: 'journal',
          title: 'A quiet moment to reflect',
          body: 'How was today? Jot down a line or two, no pressure.',
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        ),
      );
    }

    if (settings.isEnabled(AppModule.habits)) {
      for (final habit in await _habits.getHabits()) {
        final time = habit.reminder;
        if (time == null) continue;
        final body = habit.description.isEmpty ? 'Whenever you are ready.' : habit.description;
        switch (habit.frequency) {
          case HabitFrequency.daily:
            if (habit.weekdays.isEmpty || habit.weekdays.length == 7) {
              reminders.add(
                ReminderRequest(
                  key: 'habit:${habit.id}',
                  title: habit.title,
                  body: body,
                  hour: time.hour,
                  minute: time.minute,
                ),
              );
            } else {
              for (final day in habit.weekdays) {
                reminders.add(
                  ReminderRequest(
                    key: 'habit:${habit.id}:$day',
                    title: habit.title,
                    body: body,
                    hour: time.hour,
                    minute: time.minute,
                    weekday: day,
                  ),
                );
              }
            }
          case HabitFrequency.weekly:
            reminders.add(
              ReminderRequest(
                key: 'habit:${habit.id}:weekly',
                title: habit.title,
                body: body,
                hour: time.hour,
                minute: time.minute,
                weekday: habit.weekdays.isEmpty ? DateTime.monday : habit.weekdays.first,
              ),
            );
          case HabitFrequency.monthly:
            reminders.add(
              ReminderRequest(
                key: 'habit:${habit.id}:monthly',
                title: habit.title,
                body: body,
                hour: time.hour,
                minute: time.minute,
                dayOfMonth: 1,
              ),
            );
        }
      }
    }

    if (settings.deadlineReminderDays > 0) {
      final today = _now();
      for (final goal in await _goals.getGoals()) {
        final target = goal.targetDate;
        if (target == null || goal.status == GoalStatus.completed || goal.status == GoalStatus.onHold) continue;
        final remindOn = target.subtract(Duration(days: settings.deadlineReminderDays));
        if (remindOn.isBefore(today)) continue;
        reminders.add(
          ReminderRequest(
            key: 'goal:${goal.id}',
            title: goal.title,
            body:
                'Your target date is in ${settings.deadlineReminderDays} days. Adjust it anytime, it is your journey.',
            hour: 9,
            minute: 0,
            date: remindOn,
          ),
        );
      }
    }
    return reminders;
  }

  Future<void> sync() async {
    try {
      await _service.replaceAll(await build());
    } catch (_) {
      // Reminders are a nicety; never let them break the app.
    }
  }
}
