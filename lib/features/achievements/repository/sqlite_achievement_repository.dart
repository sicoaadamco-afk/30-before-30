import '../../../core/database/data_change_bus.dart';
import '../../../core/database/db_tables.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/validators.dart';
import '../models/achievement.dart';
import 'achievement_repository.dart';

class SqliteAchievementRepository extends SqliteRepository implements AchievementRepository {
  SqliteAchievementRepository(super.database, {super.clock});

  @override
  Future<List<Achievement>> getAchievements() async {
    final rows = await db.query(DbTables.achievements, orderBy: 'achieved_on DESC');
    return rows.map(Achievement.fromMap).toList();
  }

  @override
  Future<Achievement> saveAchievement(Achievement achievement) async {
    Validators.ensure(Validators.requiredText(achievement.title, field: 'Title'));
    final timestamp = now();
    final existing = await db.query(DbTables.achievements, where: 'id = ?', whereArgs: [achievement.id]);
    late Achievement stored;
    if (existing.isEmpty) {
      stored = achievement.copyWith(createdAt: timestamp, updatedAt: timestamp);
      await db.insert(DbTables.achievements, stored.toMap());
    } else {
      stored = achievement.copyWith(updatedAt: timestamp);
      await db.update(DbTables.achievements, stored.toMap(), where: 'id = ?', whereArgs: [achievement.id]);
    }
    notify({DataScope.achievements});
    return stored;
  }

  @override
  Future<void> deleteAchievement(String id) async {
    await db.delete(DbTables.achievements, where: 'id = ?', whereArgs: [id]);
    notify({DataScope.achievements});
  }
}
