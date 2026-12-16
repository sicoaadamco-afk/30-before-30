import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:thirty_before_thirty/core/database/app_database.dart';

/// Opens a fresh, isolated database with the real migrations.
/// Pass a [path] to reopen the same file (persistence tests).
Future<AppDatabase> openTestDatabase({String? path}) async {
  sqfliteFfiInit();
  final file = path ?? '${Directory.systemTemp.createTempSync('t30_').path}/test.db';
  final db = AppDatabase(factory: databaseFactoryFfiNoIsolate, path: file);
  await db.open();
  return db;
}
