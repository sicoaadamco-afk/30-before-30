import '../../achievements/models/achievement.dart';
import '../../books/models/book.dart';
import '../../goals/models/category.dart';
import '../../goals/models/goal.dart';
import '../../goals/models/milestone.dart';
import '../../habits/models/habit.dart';
import '../../journal/models/journal_entry.dart';

/// A read-only copy of all user data, used by the read-heavy features
/// (calendar, statistics, Memory Lane, Year Wrapped, PDF export).
class JourneySnapshot {
  const JourneySnapshot({
    this.categories = const [],
    this.goals = const [],
    this.milestones = const [],
    this.journal = const [],
    this.habits = const [],
    this.habitLogs = const {},
    this.books = const [],
    this.achievements = const [],
  });

  final List<Category> categories;

  /// Includes archived goals.
  final List<Goal> goals;
  final List<Milestone> milestones;
  final List<JournalEntry> journal;
  final List<Habit> habits;

  /// habitId -> completion day keys.
  final Map<String, Set<String>> habitLogs;
  final List<Book> books;
  final List<Achievement> achievements;

  List<Goal> get activeGoals => goals.where((g) => !g.archived).toList();
  List<Goal> get completedGoals => goals.where((g) => g.isCompleted).toList();

  Category? category(String? id) => id == null ? null : categories.where((c) => c.id == id).firstOrNull;
  Goal? goal(String? id) => id == null ? null : goals.where((g) => g.id == id).firstOrNull;
}
