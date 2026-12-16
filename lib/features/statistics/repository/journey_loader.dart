import '../../achievements/repository/achievement_repository.dart';
import '../../books/repository/book_repository.dart';
import '../../goals/repository/category_repository.dart';
import '../../goals/repository/goal_repository.dart';
import '../../habits/repository/habit_repository.dart';
import '../../journal/repository/journal_repository.dart';
import '../models/journey_snapshot.dart';

/// Loads a [JourneySnapshot] through the repositories (never the DB directly).
class JourneyLoader {
  JourneyLoader({
    required this.categories,
    required this.goals,
    required this.journal,
    required this.habits,
    required this.books,
    required this.achievements,
  });

  final CategoryRepository categories;
  final GoalRepository goals;
  final JournalRepository journal;
  final HabitRepository habits;
  final BookRepository books;
  final AchievementRepository achievements;

  Future<JourneySnapshot> load() async {
    final logs = <String, Set<String>>{};
    for (final log in await habits.getLogs()) {
      logs.putIfAbsent(log.habitId, () => <String>{}).add(log.day);
    }
    return JourneySnapshot(
      categories: await categories.getCategories(),
      goals: await goals.getGoals(includeArchived: true),
      milestones: await goals.getAllMilestones(),
      journal: await journal.getEntries(),
      habits: await habits.getHabits(includeArchived: true),
      habitLogs: logs,
      books: await books.getBooks(),
      achievements: await achievements.getAchievements(),
    );
  }
}
