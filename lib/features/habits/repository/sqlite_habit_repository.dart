import 'package:sqflite/sqflite.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/database/db_tables.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/date_x.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/validators.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import 'habit_repository.dart';

class SqliteHabitRepository extends SqliteRepository implements HabitRepository {
  SqliteHabitRepository(super.database, {super.clock});

  @override
  Future<List<Habit>> getHabits({bool includeArchived = false}) async {
    final rows = await db.query(
      DbTables.habits,
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(Habit.fromMap).toList();
  }

  @override
  Future<Habit?> getHabit(String id) async {
    final rows = await db.query(DbTables.habits, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Habit.fromMap(rows.first);
  }

  @override
  Future<Habit> saveHabit(Habit habit) async {
    Validators.ensure(Validators.requiredText(habit.title, field: 'Habit name', max: 80));
    if (habit.targetCount < 1) throw const ValidationException('Target must be at least 1');
    if (habit.weekdays.any((d) => d < 1 || d > 7)) throw const ValidationException('Invalid weekday');
    final timestamp = now();
    final existing = await getHabit(habit.id);
    late Habit stored;
    if (existing == null) {
      stored = habit.copyWith(
        sortOrder: await nextSortOrder(DbTables.habits),
        createdAt: timestamp,
        updatedAt: timestamp,
      );
      await db.insert(DbTables.habits, stored.toMap());
    } else {
      stored = habit.copyWith(updatedAt: timestamp, createdAt: existing.createdAt);
      await db.update(DbTables.habits, stored.toMap(), where: 'id = ?', whereArgs: [habit.id]);
    }
    notify({DataScope.habits});
    return stored;
  }

  @override
  Future<void> deleteHabit(String id) async {
    await db.delete(DbTables.habits, where: 'id = ?', whereArgs: [id]);
    notify({DataScope.habits, DataScope.habitLogs});
  }

  @override
  Future<void> setArchived(String id, bool archived) async {
    final count = await db.update(
      DbTables.habits,
      {'archived': archived ? 1 : 0, 'updated_at': now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count == 0) throw const AppException('That habit no longer exists.');
    notify({DataScope.habits});
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    await writeSortOrder(DbTables.habits, orderedIds);
    notify({DataScope.habits});
  }

  @override
  Future<List<HabitLog>> getLogs({String? habitId}) async {
    final rows = await db.query(
      DbTables.habitLogs,
      where: habitId == null ? null : 'habit_id = ?',
      whereArgs: habitId == null ? null : [habitId],
      orderBy: 'day ASC',
    );
    return rows.map(HabitLog.fromMap).toList();
  }

  @override
  Future<void> setDone(String habitId, DateTime day, bool done) async {
    if (done) {
      await db.insert(
        DbTables.habitLogs,
        HabitLog(id: IdGenerator.next(), habitId: habitId, day: day.dayKey, createdAt: now()).toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } else {
      await db.delete(DbTables.habitLogs, where: 'habit_id = ? AND day = ?', whereArgs: [habitId, day.dayKey]);
    }
    notify({DataScope.habitLogs});
  }
}
