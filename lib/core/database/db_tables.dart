/// Table names, kept in one place for repositories, backup and migrations.
class DbTables {
  DbTables._();

  static const categories = 'categories';
  static const goals = 'goals';
  static const milestones = 'milestones';
  static const journalEntries = 'journal_entries';
  static const habits = 'habits';
  static const habitLogs = 'habit_logs';
  static const books = 'books';
  static const achievements = 'achievements';
  static const goalTemplates = 'goal_templates';

  /// Ordered so that parents come before children (important for restore).
  static const all = [
    categories,
    goals,
    milestones,
    journalEntries,
    habits,
    habitLogs,
    books,
    achievements,
    goalTemplates,
  ];
}
