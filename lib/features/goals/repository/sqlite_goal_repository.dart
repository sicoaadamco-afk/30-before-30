import 'package:sqflite/sqflite.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/database/db_tables.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/validators.dart';
import '../models/goal.dart';
import '../models/goal_status.dart';
import '../models/milestone.dart';
import 'goal_repository.dart';
import 'goal_rules.dart';

class SqliteGoalRepository extends SqliteRepository implements GoalRepository {
  SqliteGoalRepository(super.database, {super.clock});

  static const _goalScopes = {DataScope.goals};
  static const _milestoneScopes = {DataScope.goals, DataScope.milestones};

  @override
  Future<List<Goal>> getGoals({bool includeArchived = false}) async {
    final rows = await db.query(
      DbTables.goals,
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(Goal.fromMap).toList();
  }

  @override
  Future<Goal?> getGoal(String id) async {
    final rows = await db.query(DbTables.goals, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Goal.fromMap(rows.first);
  }

  Future<Goal> _require(String id, [DatabaseExecutor? executor]) async {
    final rows = await (executor ?? db).query(DbTables.goals, where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) throw const AppException('That goal no longer exists.');
    return Goal.fromMap(rows.first);
  }

  void _validate(Goal goal) {
    Validators.ensure(Validators.requiredText(goal.title, field: 'Title'));
    Validators.ensureDateOrder(goal.startDate, goal.targetDate);
    if (goal.progress < 0 || goal.progress > 100) {
      throw const ValidationException('Progress must be between 0 and 100');
    }
  }

  @override
  Future<Goal> saveGoal(Goal goal) async {
    _validate(goal);
    final timestamp = now();
    final existing = await getGoal(goal.id);
    final order = existing == null ? await nextSortOrder(DbTables.goals) : goal.sortOrder;
    late Goal stored;
    await db.transaction((txn) async {
      if (existing == null) {
        stored = goal.copyWith(sortOrder: order, createdAt: timestamp, updatedAt: timestamp);
        await txn.insert(DbTables.goals, stored.toMap());
      } else {
        stored = goal.copyWith(updatedAt: timestamp);
        final milestones = await _milestonesFor(goal.id, txn);
        stored = GoalRules.applyMilestones(stored, milestones);
        await txn.update(DbTables.goals, stored.toMap(), where: 'id = ?', whereArgs: [goal.id]);
      }
    });
    notify(_goalScopes);
    return stored;
  }

  @override
  Future<void> deleteGoal(String id) async {
    await db.delete(DbTables.goals, where: 'id = ?', whereArgs: [id]);
    notify({..._milestoneScopes, DataScope.journal, DataScope.habits});
  }

  @override
  Future<void> reorderGoals(List<String> orderedIds) async {
    await writeSortOrder(DbTables.goals, orderedIds);
    notify(_goalScopes);
  }

  @override
  Future<Goal> duplicateGoal(String id) async {
    final source = await _require(id);
    final timestamp = now();
    final copyId = IdGenerator.next();
    final order = await nextSortOrder(DbTables.goals);
    late Goal copy;
    await db.transaction((txn) async {
      copy = source.copyWith(
        id: copyId,
        title: '${source.title} (copy)',
        status: GoalStatus.notStarted,
        progress: 0,
        completedAt: () => null,
        reflection: '',
        photos: const [],
        archived: false,
        sortOrder: order,
        createdAt: timestamp,
        updatedAt: timestamp,
      );
      await txn.insert(DbTables.goals, copy.toMap());
      for (final m in await _milestonesFor(id, txn)) {
        await txn.insert(
          DbTables.milestones,
          m
              .copyWith(
                id: IdGenerator.next(),
                goalId: copyId,
                completed: false,
                completedAt: () => null,
                createdAt: timestamp,
                updatedAt: timestamp,
              )
              .toMap(),
        );
      }
    });
    notify(_milestoneScopes);
    return copy;
  }

  Future<void> _mutate(String id, Goal Function(Goal goal) change, {Set<DataScope> scopes = _goalScopes}) async {
    await db.transaction((txn) async {
      final goal = await _require(id, txn);
      final updated = change(goal).copyWith(updatedAt: now());
      await txn.update(DbTables.goals, updated.toMap(), where: 'id = ?', whereArgs: [id]);
    });
    notify(scopes);
  }

  @override
  Future<void> setArchived(String id, bool archived) => _mutate(id, (g) => g.copyWith(archived: archived));

  @override
  Future<void> setStatus(String id, GoalStatus status) => _mutate(id, (g) => GoalRules.withStatus(g, status, now()));

  @override
  Future<void> setProgress(String id, int progress) => _mutate(id, (g) => GoalRules.withProgress(g, progress));

  @override
  Future<void> setCategory(String id, String? categoryId) =>
      _mutate(id, (g) => g.copyWith(categoryId: () => categoryId));

  // ---------------------------------------------------------------- milestones

  Future<List<Milestone>> _milestonesFor(String goalId, DatabaseExecutor executor) async {
    final rows = await executor.query(
      DbTables.milestones,
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(Milestone.fromMap).toList();
  }

  Future<void> _recalculate(String goalId, DatabaseExecutor txn) async {
    final rows = await txn.query(DbTables.goals, where: 'id = ?', whereArgs: [goalId], limit: 1);
    if (rows.isEmpty) return;
    final goal = Goal.fromMap(rows.first);
    final updated = GoalRules.applyMilestones(goal, await _milestonesFor(goalId, txn));
    if (updated != goal) {
      await txn.update(
        DbTables.goals,
        updated.copyWith(updatedAt: now()).toMap(),
        where: 'id = ?',
        whereArgs: [goalId],
      );
    }
  }

  @override
  Future<List<Milestone>> getMilestones(String goalId) => _milestonesFor(goalId, db);

  @override
  Future<List<Milestone>> getAllMilestones() async {
    final rows = await db.query(DbTables.milestones, orderBy: 'target_date ASC');
    return rows.map(Milestone.fromMap).toList();
  }

  @override
  Future<Milestone> saveMilestone(Milestone milestone) async {
    Validators.ensure(Validators.requiredText(milestone.title, field: 'Milestone title'));
    final timestamp = now();
    late Milestone stored;
    await db.transaction((txn) async {
      await _require(milestone.goalId, txn);
      final existing = await txn.query(DbTables.milestones, where: 'id = ?', whereArgs: [milestone.id]);
      if (existing.isEmpty) {
        final order = await txn.rawQuery(
          'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM ${DbTables.milestones} WHERE goal_id = ?',
          [milestone.goalId],
        );
        stored = milestone.copyWith(
          sortOrder: order.first['next'] as int? ?? 0,
          createdAt: timestamp,
          updatedAt: timestamp,
        );
        await txn.insert(DbTables.milestones, stored.toMap());
      } else {
        stored = milestone.copyWith(updatedAt: timestamp);
        await txn.update(DbTables.milestones, stored.toMap(), where: 'id = ?', whereArgs: [milestone.id]);
      }
      await _recalculate(milestone.goalId, txn);
    });
    notify(_milestoneScopes);
    return stored;
  }

  @override
  Future<void> deleteMilestone(String id) async {
    await db.transaction((txn) async {
      final rows = await txn.query(DbTables.milestones, where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) return;
      final goalId = rows.first['goal_id'] as String;
      await txn.delete(DbTables.milestones, where: 'id = ?', whereArgs: [id]);
      await _recalculate(goalId, txn);
    });
    notify(_milestoneScopes);
  }

  @override
  Future<void> toggleMilestone(String id, bool completed) async {
    await db.transaction((txn) async {
      final rows = await txn.query(DbTables.milestones, where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) throw const AppException('That milestone no longer exists.');
      final milestone = Milestone.fromMap(rows.first);
      final updated = milestone.copyWith(
        completed: completed,
        completedAt: () => completed ? now() : null,
        updatedAt: now(),
      );
      await txn.update(DbTables.milestones, updated.toMap(), where: 'id = ?', whereArgs: [id]);
      await _recalculate(milestone.goalId, txn);
    });
    notify(_milestoneScopes);
  }

  @override
  Future<void> reorderMilestones(String goalId, List<String> orderedIds) async {
    await writeSortOrder(DbTables.milestones, orderedIds);
    notify(_milestoneScopes);
  }
}
