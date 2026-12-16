import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// The web build runs SQLite as WebAssembly and saves it in IndexedDB.
void setUpDatabaseFactory() {
  databaseFactory = databaseFactoryFfiWeb;
}

String? debugInitialRoute() => null;
