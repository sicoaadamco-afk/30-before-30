import 'dart:js_interop';

import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// The web build runs SQLite as WebAssembly and saves it in IndexedDB,
/// through a shared worker so several open copies (browser tab and
/// installed app) never write over each other.
void setUpDatabaseFactory() {
  databaseFactory = databaseFactoryFfiWeb;
}

/// Used when the shared worker does not answer: same saved data, opened
/// directly in the page instead.
void useDatabaseWithoutWorker() {
  databaseFactory = databaseFactoryFfiWebNoWebWorker;
}

String? debugInitialRoute() => null;

@JS('t30StartupStep')
external void _step(JSString step);

@JS('t30StartupDone')
external void _done();

/// Tells the page's startup watchdog (index.html) how far start-up got.
void reportStartupStep(String step) {
  try {
    _step(step.toJS);
  } catch (_) {}
}

@JS('t30StartupWarning')
external void _warn(JSString message);

void reportStartupWarning(String message) {
  try {
    _warn(message.toJS);
  } catch (_) {}
}

void reportStartupDone() {
  try {
    _done();
  } catch (_) {}
}
