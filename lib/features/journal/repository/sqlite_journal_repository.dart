import '../../../core/database/data_change_bus.dart';
import '../../../core/database/db_tables.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/result.dart';
import '../models/journal_entry.dart';
import 'journal_repository.dart';

class SqliteJournalRepository extends SqliteRepository implements JournalRepository {
  SqliteJournalRepository(super.database, {super.clock});

  @override
  Future<List<JournalEntry>> getEntries() async {
    final rows = await db.query(DbTables.journalEntries, orderBy: 'entry_date DESC');
    return rows.map(JournalEntry.fromMap).toList();
  }

  @override
  Future<List<JournalEntry>> getEntriesForGoal(String goalId) async {
    final rows = await db.query(
      DbTables.journalEntries,
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'entry_date DESC',
    );
    return rows.map(JournalEntry.fromMap).toList();
  }

  @override
  Future<JournalEntry?> getEntry(String id) async {
    final rows = await db.query(DbTables.journalEntries, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : JournalEntry.fromMap(rows.first);
  }

  @override
  Future<JournalEntry> saveEntry(JournalEntry entry) async {
    if (entry.title.trim().isEmpty && entry.body.trim().isEmpty && entry.photos.isEmpty) {
      throw const ValidationException('Write something or add a photo before saving');
    }
    final timestamp = now();
    final exists = (await getEntry(entry.id)) != null;
    final stored = entry.copyWith(updatedAt: timestamp, createdAt: exists ? entry.createdAt : timestamp);
    if (exists) {
      await db.update(DbTables.journalEntries, stored.toMap(), where: 'id = ?', whereArgs: [entry.id]);
    } else {
      await db.insert(DbTables.journalEntries, stored.toMap());
    }
    notify({DataScope.journal});
    return stored;
  }

  @override
  Future<void> deleteEntry(String id) async {
    await db.delete(DbTables.journalEntries, where: 'id = ?', whereArgs: [id]);
    notify({DataScope.journal});
  }
}
