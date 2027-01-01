import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Desktop builds (handy for development previews) use the FFI SQLite engine;
/// phones use the built-in sqflite plugin.
void setUpDatabaseFactory() {
  if (Platform.isLinux || Platform.isWindows) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
}

String? debugInitialRoute() => Platform.environment['T30_INITIAL_ROUTE'];

void useDatabaseWithoutWorker() {}

void reportStartupStep(String step) {}

void reportStartupDone() {}

void reportStartupWarning(String message) {}
