import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:thirty_before_thirty/core/database/app_database.dart';
import 'package:thirty_before_thirty/core/database/data_change_bus.dart';
import 'package:thirty_before_thirty/core/utilities/result.dart';
import 'package:thirty_before_thirty/features/goals/models/goal.dart';
import 'package:thirty_before_thirty/features/goals/models/goal_status.dart';
import 'package:thirty_before_thirty/features/goals/models/milestone.dart';
import 'package:thirty_before_thirty/features/goals/repository/sqlite_category_repository.dart';
import 'package:thirty_before_thirty/features/goals/repository/sqlite_goal_repository.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase database;
  late SqliteGoalRepository repo;
  final now = DateTime(2026, 3, 1, 10);

  Goal goal(String id, {String title = 'Learn to swim'}) =>
      Goal(id: id, title: title, createdAt: now, updatedAt: now);

  Milestone milestone(String id, String goalId) =>
      Milestone(id: id, goalId: goalId, title: 'Step $id', createdAt: now, updatedAt: now);

  setUp(() async {
    database = await openTestDatabase();
    repo = SqliteGoalRepository(database, clock: () => now);
  });

  tearDown(() => database.close());

  test('seeds the eight default categories on first run', () async {
    final categories = await SqliteCategoryRepository(database).getCategories();
    expect(categories.map((c) => c.name), contains('Travel & Adventure'));
    expect(categories, hasLength(8));
  });

  test('saves, reads, updates and deletes a goal', () async {
    await repo.saveGoal(goal('g1'));
    expect((await repo.getGoals()).single.title, 'Learn to swim');

    final stored = (await repo.getGoal('g1'))!;
    await repo.saveGoal(stored.copyWith(title: 'Swim 1km'));
    expect((await repo.getGoal('g1'))!.title, 'Swim 1km');

    await repo.deleteGoal('g1');
    expect(await repo.getGoals(), isEmpty);
  });

  test('rejects an empty title and a target date before the start date', () async {
    expect(() => repo.saveGoal(goal('g1', title: '  ')), throwsA(isA<ValidationException>()));
    final bad = goal('g2').copyWith(startDate: () => DateTime(2026, 5, 1), targetDate: () => DateTime(2026, 1, 1));
    expect(() => repo.saveGoal(bad), throwsA(isA<ValidationException>()));
  });

  test('milestones drive progress and move the goal to in progress', () async {
    await repo.saveGoal(goal('g1'));
    for (final id in ['m1', 'm2', 'm3', 'm4']) {
      await repo.saveMilestone(milestone(id, 'g1'));
    }
    await repo.toggleMilestone('m1', true);
    var g = (await repo.getGoal('g1'))!;
    expect(g.progress, 25);
    expect(g.status, GoalStatus.inProgress);

    await repo.toggleMilestone('m2', true);
    await repo.deleteMilestone('m4');
    g = (await repo.getGoal('g1'))!;
    expect(g.progress, 67);
    expect(g.isCompleted, isFalse, reason: 'finishing is always the user\'s choice');
  });

  test('completing sets progress to 100 and a completion date', () async {
    await repo.saveGoal(goal('g1'));
    await repo.setStatus('g1', GoalStatus.completed);
    final g = (await repo.getGoal('g1'))!;
    expect(g.progress, 100);
    expect(g.completedAt, now);
  });

  test('duplicate copies milestones but resets progress', () async {
    await repo.saveGoal(goal('g1'));
    await repo.saveMilestone(milestone('m1', 'g1'));
    await repo.toggleMilestone('m1', true);
    final copy = await repo.duplicateGoal('g1');
    final milestones = await repo.getMilestones(copy.id);
    expect(copy.title, 'Learn to swim (copy)');
    expect(milestones.single.completed, isFalse);
    expect(copy.progress, 0);
  });

  test('reorder, archive and cascade delete of milestones', () async {
    await repo.saveGoal(goal('a', title: 'A'));
    await repo.saveGoal(goal('b', title: 'B'));
    await repo.reorderGoals(['b', 'a']);
    expect((await repo.getGoals()).map((g) => g.id), ['b', 'a']);

    await repo.setArchived('a', true);
    expect((await repo.getGoals()).map((g) => g.id), ['b']);
    expect((await repo.getGoals(includeArchived: true)), hasLength(2));

    await repo.saveMilestone(milestone('m1', 'b'));
    await repo.deleteGoal('b');
    expect(await repo.getAllMilestones(), isEmpty);
  });

  test('notifies listeners after writes', () async {
    final events = <Set<DataScope>>[];
    final sub = database.bus.stream.listen(events.add);
    await repo.saveGoal(goal('g1'));
    await Future<void>.delayed(Duration.zero);
    expect(events.single, contains(DataScope.goals));
    await sub.cancel();
  });

  test('data persists after closing and reopening the database', () async {
    final path = '${Directory.systemTemp.createTempSync('t30_').path}/persist.db';
    final first = await openTestDatabase(path: path);
    await SqliteGoalRepository(first, clock: () => now).saveGoal(goal('keep'));
    await first.close();

    final second = await openTestDatabase(path: path);
    expect((await SqliteGoalRepository(second).getGoal('keep'))?.title, 'Learn to swim');
    await second.close();
  });
}
