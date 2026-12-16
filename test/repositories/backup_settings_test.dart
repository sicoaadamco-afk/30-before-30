import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thirty_before_thirty/core/database/app_database.dart';
import 'package:thirty_before_thirty/core/services/backup_service.dart';
import 'package:thirty_before_thirty/core/services/reminder_service.dart';
import 'package:thirty_before_thirty/core/utilities/result.dart';
import 'package:thirty_before_thirty/core/theme/app_colors.dart';
import 'package:thirty_before_thirty/features/goals/models/goal.dart';
import 'package:thirty_before_thirty/features/goals/models/goal_status.dart';
import 'package:thirty_before_thirty/features/goals/repository/sqlite_goal_repository.dart';
import 'package:thirty_before_thirty/features/habits/models/habit.dart';
import 'package:thirty_before_thirty/features/habits/repository/sqlite_habit_repository.dart';
import 'package:thirty_before_thirty/features/settings/models/app_settings.dart';
import 'package:thirty_before_thirty/features/settings/repository/settings_repository.dart';
import 'package:thirty_before_thirty/features/settings/services/reminder_scheduler.dart';

import '../helpers/fakes.dart';
import '../helpers/test_db.dart';

void main() {
  late AppDatabase database;
  late PrefsSettingsRepository settings;
  final now = DateTime(2026, 7, 1, 8);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = await openTestDatabase();
    settings = PrefsSettingsRepository(await SharedPreferences.getInstance(), database.bus);
  });
  tearDown(() => database.close());

  test('settings survive a JSON round trip and tolerate unknown keys', () async {
    final custom = const AppSettings().copyWith(
      appName: 'My Twenties',
      themeMode: ThemeMode.dark,
      accent: AccentPalette.clay,
      birthday: () => DateTime(1999, 2, 28),
      statusLabels: {GoalStatus.onHold: 'Resting'},
      dashboardWidgets: [DashboardWidgetType.tracker, DashboardWidgetType.summary],
      disabledModules: {AppModule.books},
      currencyCode: 'USD',
    );
    await settings.save(custom);
    expect(settings.load(), custom);
    expect(AppSettings.fromJson({'appName': 'X', 'unknown': 1}).appName, 'X');
    expect(const AppSettings().currencyCode, 'PHP');
  });

  test('backup and restore round trip replaces data and restores photos', () async {
    final goals = SqliteGoalRepository(database, clock: () => now);
    await goals.saveGoal(Goal(id: 'g1', title: 'Climb Mt. Pulag', photos: const ['p1.jpg'], createdAt: now, updatedAt: now));
    final images = FakeImageStorage()..files['p1.jpg'] = [1, 2, 3];
    await settings.save(const AppSettings(displayName: 'Ada'));
    final backup = BackupService(database, settings, images);
    final json = await backup.createBackupJson();

    // Wipe and change things, then restore.
    await goals.deleteGoal('g1');
    await goals.saveGoal(Goal(id: 'g2', title: 'Temporary', createdAt: now, updatedAt: now));
    images.files.clear();
    await settings.save(const AppSettings(displayName: 'Someone else'));

    final summary = await backup.restore(json);
    expect((await goals.getGoals()).map((g) => g.id), ['g1']);
    expect(images.files['p1.jpg'], [1, 2, 3]);
    expect(settings.load().displayName, 'Ada');
    expect(summary.photos, 1);
  });

  test('restore rejects files that are not backups and leaves data intact', () async {
    final goals = SqliteGoalRepository(database, clock: () => now);
    await goals.saveGoal(Goal(id: 'g1', title: 'Keep me', createdAt: now, updatedAt: now));
    final backup = BackupService(database, settings, FakeImageStorage());
    expect(() => backup.restore('not json'), throwsA(isA<AppException>()));
    expect(() => backup.restore('{"app":"other"}'), throwsA(isA<AppException>()));
    expect(await goals.getGoals(), hasLength(1));
  });

  test('reminder scheduler builds habit, journal and deadline reminders only when enabled', () async {
    final habits = SqliteHabitRepository(database, clock: () => now);
    final goals = SqliteGoalRepository(database, clock: () => now);
    await habits.saveHabit(Habit(
      id: 'h1',
      title: 'Pilates',
      weekdays: const [1, 3],
      reminderTime: '07:30',
      color: Colors.green,
      createdAt: now,
      updatedAt: now,
    ));
    await goals.saveGoal(Goal(id: 'g1', title: 'Half marathon', targetDate: DateTime(2026, 8, 1), createdAt: now, updatedAt: now));
    final service = NoopReminderService();
    final scheduler = ReminderScheduler(service, settings, habits, goals, clock: () => now);

    await scheduler.sync();
    expect(service.scheduled, isEmpty, reason: 'reminders are opt-in');

    await settings.save(const AppSettings(remindersEnabled: true, journalReminder: '21:00', deadlineReminderDays: 3));
    await scheduler.sync();
    expect(service.scheduled.map((r) => r.key), containsAll(['journal', 'habit:h1:1', 'habit:h1:3', 'goal:g1']));
    expect(service.scheduled.firstWhere((r) => r.key == 'goal:g1').date, DateTime(2026, 7, 29));
  });
}
