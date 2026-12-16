import 'package:sqflite/sqflite.dart';

import 'app_database.dart';
import 'data_change_bus.dart';

typedef Clock = DateTime Function();

/// Shared plumbing for SQLite-backed repositories.
abstract class SqliteRepository {
  SqliteRepository(this.database, {Clock? clock}) : now = clock ?? DateTime.now;

  final AppDatabase database;
  final Clock now;

  Database get db => database.db;
  DataChangeBus get bus => database.bus;

  void notify(Set<DataScope> scopes) => bus.notify(scopes);

  /// Writes [orderedIds] positions into `sort_order` in one transaction.
  Future<void> writeSortOrder(String table, List<String> orderedIds) async {
    final batch = db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update(table, {'sort_order': i}, where: 'id = ?', whereArgs: [orderedIds[i]]);
    }
    await batch.commit(noResult: true);
  }

  Future<int> nextSortOrder(String table, {String? where, List<Object?>? whereArgs}) async {
    final rows = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM $table${where == null ? '' : ' WHERE $where'}',
      whereArgs,
    );
    return (rows.first['next'] as int?) ?? 0;
  }
}
