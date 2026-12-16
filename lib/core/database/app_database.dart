import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'data_change_bus.dart';
import 'migrations.dart';

/// Owns the SQLite connection and schema versioning.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this._path, DataChangeBus? bus})
    : _factory = factory ?? databaseFactory,
      bus = bus ?? DataChangeBus();

  static const fileName = 'thirty_before_thirty.db';
  static int get schemaVersion => migrations.keys.reduce((a, b) => a > b ? a : b);

  final DatabaseFactory _factory;
  final String? _path;
  final DataChangeBus bus;
  Database? _db;

  Database get db {
    final database = _db;
    if (database == null) throw StateError('AppDatabase.open() was not called');
    return database;
  }

  Future<void> open() async {
    if (_db != null) return;
    final path = _path ?? p.join(await _factory.getDatabasesPath(), fileName);
    _db = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _migrate(db, 0, version),
        onUpgrade: _migrate,
      ),
    );
  }

  static Future<void> _migrate(Database db, int from, int to) async {
    final batchDb = db;
    await batchDb.transaction((txn) async {
      for (var v = from + 1; v <= to; v++) {
        final migration = migrations[v];
        if (migration != null) await migration(txn);
      }
    });
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
