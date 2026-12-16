import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thirty_before_thirty/core/constants/app_constants.dart';
import 'package:thirty_before_thirty/core/database/app_database.dart';
import 'package:thirty_before_thirty/core/database/data_change_bus.dart';
import 'package:thirty_before_thirty/core/utilities/result.dart';
import 'package:thirty_before_thirty/core/utilities/view_status.dart';
import 'package:thirty_before_thirty/features/achievements/repository/sqlite_achievement_repository.dart';
import 'package:thirty_before_thirty/features/dashboard/cubit/dashboard_cubit.dart';
import 'package:thirty_before_thirty/features/goals/cubit/goals_cubit.dart';
import 'package:thirty_before_thirty/features/goals/models/goal.dart';
import 'package:thirty_before_thirty/features/goals/models/goal_status.dart';
import 'package:thirty_before_thirty/features/goals/models/milestone.dart';
import 'package:thirty_before_thirty/features/goals/repository/goal_repository.dart';
import 'package:thirty_before_thirty/features/goals/repository/sqlite_goal_repository.dart';
import 'package:thirty_before_thirty/features/habits/cubit/habits_cubit.dart';
import 'package:thirty_before_thirty/features/habits/models/habit.dart';
import 'package:thirty_before_thirty/features/habits/repository/sqlite_habit_repository.dart';
import 'package:thirty_before_thirty/features/journal/cubit/journal_cubit.dart';
import 'package:thirty_before_thirty/features/journal/models/journal_entry.dart';
import 'package:thirty_before_thirty/features/journal/repository/sqlite_journal_repository.dart';
import 'package:thirty_before_thirty/features/settings/cubit/settings_cubit.dart';
import 'package:thirty_before_thirty/features/settings/models/app_settings.dart';
import 'package:thirty_before_thirty/features/settings/repository/settings_repository.dart';

import '../helpers/test_db.dart';

class MockGoalRepository extends Mock implements GoalRepository {}

Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  final t = DateTime(2026, 6, 1, 9);
  Goal goal(String id, {GoalStatus status = GoalStatus.notStarted, int progress = 0, String? category, bool archived = false}) =>
      Goal(id: id, title: 'Goal $id', status: status, progress: progress, categoryId: category, archived: archived, createdAt: t, updatedAt: t);

  group('GoalsCubit (mocked repository)', () {
    late MockGoalRepository repo;
    late DataChangeBus bus;

    setUp(() {
      repo = MockGoalRepository();
      bus = DataChangeBus();
    });

    blocTest<GoalsCubit, GoalsState>(
      'loads goals and becomes ready',
      setUp: () => when(() => repo.getGoals(includeArchived: true)).thenAnswer((_) async => [goal('a'), goal('b')]),
      build: () => GoalsCubit(repo, bus),
      act: (c) => c.load(),
      expect: () => [
        isA<GoalsState>().having((s) => s.status, 'status', ViewStatus.loading),
        isA<GoalsState>().having((s) => s.status, 'status', ViewStatus.ready).having((s) => s.goals.length, 'count', 2),
      ],
    );

    blocTest<GoalsCubit, GoalsState>(
      'emits a friendly failure when loading throws',
      setUp: () => when(() => repo.getGoals(includeArchived: true)).thenThrow(Exception('disk')),
      build: () => GoalsCubit(repo, bus),
      act: (c) => c.load(),
      expect: () => [
        isA<GoalsState>().having((s) => s.status, 'status', ViewStatus.loading),
        isA<GoalsState>().having((s) => s.error, 'error', 'Could not load your goals'),
      ],
    );

    blocTest<GoalsCubit, GoalsState>(
      'reloads automatically when the goals data changes elsewhere',
      setUp: () => when(() => repo.getGoals(includeArchived: true)).thenAnswer((_) async => [goal('a')]),
      build: () => GoalsCubit(repo, bus),
      act: (c) async {
        bus.notify({DataScope.goals});
        await flush();
      },
      verify: (_) => verify(() => repo.getGoals(includeArchived: true)).called(1),
    );

    test('filters by status, category, search and archive', () {
      final state = GoalsState(goals: [
        goal('a', status: GoalStatus.completed, category: 'c1'),
        goal('b', category: 'c2'),
        goal('c', archived: true),
      ]);
      expect(state.copyWith(statusFilter: () => GoalStatus.completed).visible.map((g) => g.id), ['a']);
      expect(state.copyWith(categoryFilter: () => 'c2').visible.map((g) => g.id), ['b']);
      expect(state.copyWith(query: 'goal b').visible.map((g) => g.id), ['b']);
      expect(state.copyWith(showArchived: true).visible.map((g) => g.id), ['c']);
    });

    test('save returns a Failure with the validation message', () async {
      registerFallbackValue(goal('x'));
      when(() => repo.saveGoal(any())).thenThrow(const ValidationException('Title is required'));
      final result = await GoalsCubit(repo, bus).save(goal('x'));
      expect(result.errorOrNull, 'Title is required');
    });
  });

  group('DashboardCubit (real SQLite)', () {
    late AppDatabase db;
    setUp(() async => db = await openTestDatabase());
    tearDown(() => db.close());

    test('summarises counts, progress and upcoming dates, and refreshes on change', () async {
      final goals = SqliteGoalRepository(db, clock: () => t);
      final cubit = DashboardCubit(goals, SqliteHabitRepository(db), SqliteAchievementRepository(db), db.bus, clock: () => t);
      await goals.saveGoal(goal('a', status: GoalStatus.completed, progress: 100));
      await goals.saveGoal(goal('b', status: GoalStatus.inProgress, progress: 50).copyWith(targetDate: () => DateTime(2026, 6, 20)));
      await goals.saveGoal(goal('c'));
      await goals.saveMilestone(Milestone(id: 'm', goalId: 'c', title: 'First lesson', targetDate: DateTime(2026, 6, 5), createdAt: t, updatedAt: t));
      await cubit.load();

      var s = cubit.state;
      expect(s.status, ViewStatus.ready);
      expect([s.completed, s.inProgress, s.notStarted], [1, 1, 1]);
      expect(s.averageProgress, closeTo(0.5, 0.001));
      expect(s.upcoming.map((u) => u.date), [DateTime(2026, 6, 5), DateTime(2026, 6, 20)]);

      // Status change anywhere -> dashboard updates by itself.
      await goals.setStatus('c', GoalStatus.completed);
      await flush();
      s = cubit.state;
      expect(s.completed, 2);
      await cubit.close();
    });
  });

  group('HabitsCubit', () {
    test('toggles today and computes streaks', () async {
      final db = await openTestDatabase();
      final repo = SqliteHabitRepository(db, clock: () => t);
      await repo.saveHabit(Habit(id: 'h', title: 'Read', color: Colors.green, createdAt: t, updatedAt: t));
      final cubit = HabitsCubit(repo, db.bus, clock: () => t);
      await cubit.load();
      await cubit.toggle('h', t.subtract(const Duration(days: 1)));
      await cubit.toggle('h', t);
      await flush();
      final habit = cubit.state.byId('h')!;
      expect(cubit.state.statsFor(habit).currentStreak, 2);
      await cubit.toggle('h', t);
      await flush();
      expect(cubit.state.statsFor(habit).isDoneOn(t), isFalse);
      await cubit.close();
      await db.close();
    });
  });

  group('JournalCubit', () {
    test('searches and filters by mood and type', () async {
      final db = await openTestDatabase();
      final repo = SqliteJournalRepository(db, clock: () => t);
      await repo.saveEntry(JournalEntry(id: '1', body: 'Beach day in Siargao', mood: Mood.great, entryDate: t, createdAt: t, updatedAt: t));
      await repo.saveEntry(JournalEntry(id: '2', body: 'Tough week at work', mood: Mood.low, goalId: null, entryDate: t, createdAt: t, updatedAt: t));
      final cubit = JournalCubit(repo, db.bus);
      await cubit.load();
      cubit.search('siargao');
      expect(cubit.state.visible.map((e) => e.id), ['1']);
      cubit.search('');
      cubit.filterMood(Mood.low);
      expect(cubit.state.visible.map((e) => e.id), ['2']);
      cubit.filterMood(null);
      cubit.filterKind(JournalKind.reflections);
      expect(cubit.state.visible, isEmpty);
      await cubit.close();
      await db.close();
    });
  });

  group('SettingsCubit', () {
    late SettingsCubit cubit;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final bus = DataChangeBus();
      cubit = SettingsCubit(PrefsSettingsRepository(await SharedPreferences.getInstance(), bus), bus);
    });

    test('defaults to PHP and a Philippine-friendly date format', () {
      expect(cubit.state.currencyCode, 'PHP');
      expect(cubit.formatters.money(1500), '₱1,500.00');
      expect(cubit.formatters.date(DateTime(2026, 12, 16)), 'Dec 16, 2026');
    });

    test('persists changes and toggles modules and dashboard widgets', () async {
      await cubit.update((s) => s.copyWith(themeMode: ThemeMode.dark));
      await cubit.toggleModule(AppModule.books, false);
      await cubit.toggleDashboardWidget(DashboardWidgetType.countdown, false);
      await cubit.reorderDashboardWidgets(0, 2);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(PrefsSettingsRepository.key), contains('dark'));
      expect(cubit.state.isEnabled(AppModule.books), isFalse);
      expect(cubit.state.dashboardWidgets, isNot(contains(DashboardWidgetType.countdown)));
      expect(cubit.state.dashboardWidgets[2], DashboardWidgetType.summary);
    });
  });
}
