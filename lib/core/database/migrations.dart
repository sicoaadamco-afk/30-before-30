import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';
import 'db_tables.dart';

/// Versioned schema migrations.
///
/// To change the schema: add a new entry with the next version number and bump
/// [AppDatabase.schemaVersion]. Fresh installs run every migration in order;
/// existing installs run only the ones they have not seen yet.
typedef Migration = Future<void> Function(DatabaseExecutor db);

final Map<int, Migration> migrations = {1: _v1CoreSchema, 2: _v2AchievementsAndTemplates};

Future<void> _v1CoreSchema(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE ${DbTables.categories} (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      icon_key TEXT NOT NULL,
      color INTEGER NOT NULL,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');

  await db.execute('''
    CREATE TABLE ${DbTables.goals} (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      category_id TEXT REFERENCES ${DbTables.categories}(id) ON DELETE SET NULL,
      icon_key TEXT NOT NULL,
      cover_photo TEXT,
      priority INTEGER NOT NULL DEFAULT 1,
      start_date TEXT,
      target_date TEXT,
      status TEXT NOT NULL DEFAULT 'notStarted',
      progress INTEGER NOT NULL DEFAULT 0,
      auto_progress INTEGER NOT NULL DEFAULT 1,
      notes TEXT NOT NULL DEFAULT '',
      completed_at TEXT,
      reflection TEXT NOT NULL DEFAULT '',
      photos TEXT NOT NULL DEFAULT '[]',
      target_amount REAL,
      current_amount REAL,
      sort_order INTEGER NOT NULL DEFAULT 0,
      archived INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');
  await db.execute('CREATE INDEX idx_goals_status ON ${DbTables.goals}(status)');

  await db.execute('''
    CREATE TABLE ${DbTables.milestones} (
      id TEXT PRIMARY KEY,
      goal_id TEXT NOT NULL REFERENCES ${DbTables.goals}(id) ON DELETE CASCADE,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      target_date TEXT,
      completed INTEGER NOT NULL DEFAULT 0,
      completed_at TEXT,
      notes TEXT NOT NULL DEFAULT '',
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');
  await db.execute('CREATE INDEX idx_milestones_goal ON ${DbTables.milestones}(goal_id)');

  await db.execute('''
    CREATE TABLE ${DbTables.journalEntries} (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL DEFAULT '',
      body TEXT NOT NULL DEFAULT '',
      mood INTEGER,
      goal_id TEXT REFERENCES ${DbTables.goals}(id) ON DELETE SET NULL,
      prompt TEXT,
      entry_date TEXT NOT NULL,
      photos TEXT NOT NULL DEFAULT '[]',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');
  await db.execute('CREATE INDEX idx_journal_date ON ${DbTables.journalEntries}(entry_date)');

  await db.execute('''
    CREATE TABLE ${DbTables.habits} (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      frequency TEXT NOT NULL DEFAULT 'daily',
      weekdays TEXT NOT NULL DEFAULT '[]',
      target_count INTEGER NOT NULL DEFAULT 1,
      reminder_time TEXT,
      goal_id TEXT REFERENCES ${DbTables.goals}(id) ON DELETE SET NULL,
      icon_key TEXT NOT NULL,
      color INTEGER NOT NULL,
      archived INTEGER NOT NULL DEFAULT 0,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');

  await db.execute('''
    CREATE TABLE ${DbTables.habitLogs} (
      id TEXT PRIMARY KEY,
      habit_id TEXT NOT NULL REFERENCES ${DbTables.habits}(id) ON DELETE CASCADE,
      day TEXT NOT NULL,
      created_at TEXT NOT NULL,
      UNIQUE(habit_id, day)
    )''');

  await db.execute('''
    CREATE TABLE ${DbTables.books} (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      author TEXT NOT NULL DEFAULT '',
      cover_photo TEXT,
      genre TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'wantToRead',
      start_date TEXT,
      finished_at TEXT,
      rating INTEGER NOT NULL DEFAULT 0,
      quotes TEXT NOT NULL DEFAULT '[]',
      notes TEXT NOT NULL DEFAULT '',
      reflection TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');

  // Seed the editable default categories.
  final now = DateTime.now().toIso8601String();
  for (var i = 0; i < AppConstants.defaultCategories.length; i++) {
    final seed = AppConstants.defaultCategories[i];
    await db.insert(DbTables.categories, {
      // Fixed ids so the same starter categories match up across devices.
      'id': 'seed-$i',
      'name': seed.name,
      'icon_key': seed.iconKey,
      'color': seed.color.toARGB32(),
      'sort_order': i,
      'created_at': now,
      'updated_at': now,
    });
  }
}

Future<void> _v2AchievementsAndTemplates(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE ${DbTables.achievements} (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      category_id TEXT REFERENCES ${DbTables.categories}(id) ON DELETE SET NULL,
      achieved_on TEXT NOT NULL,
      photos TEXT NOT NULL DEFAULT '[]',
      reflection TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');

  await db.execute('''
    CREATE TABLE ${DbTables.goalTemplates} (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      category_id TEXT REFERENCES ${DbTables.categories}(id) ON DELETE SET NULL,
      icon_key TEXT NOT NULL,
      priority INTEGER NOT NULL DEFAULT 1,
      milestones TEXT NOT NULL DEFAULT '[]',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');
}
