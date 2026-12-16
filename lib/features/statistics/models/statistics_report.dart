import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilities/date_x.dart';
import '../../books/models/book.dart';
import '../../habits/models/habit_stats.dart';
import '../../memory_lane/models/memory_item.dart';
import 'journey_snapshot.dart';

class CategoryStat extends Equatable {
  const CategoryStat(this.name, this.color, this.total, this.completed);
  final String name;
  final Color color;
  final int total;
  final int completed;

  @override
  List<Object?> get props => [name, color, total, completed];
}

class MonthStat extends Equatable {
  const MonthStat(this.month, {this.goals = 0, this.milestones = 0, this.achievements = 0, this.books = 0});
  final DateTime month;
  final int goals;
  final int milestones;
  final int achievements;
  final int books;

  int get total => goals + milestones + achievements + books;

  @override
  List<Object?> get props => [month, goals, milestones, achievements, books];
}

/// Everything the statistics page shows, computed from a [JourneySnapshot].
class StatisticsReport extends Equatable {
  const StatisticsReport({
    required this.totalGoals,
    required this.completedGoals,
    required this.averageProgress,
    required this.statusCounts,
    required this.categories,
    required this.months,
    required this.cumulativeCompleted,
    required this.habitRate,
    required this.habitCheckIns,
    required this.bestStreak,
    required this.booksThisYear,
    required this.booksTotal,
    required this.mostActiveMonth,
    required this.timeline,
  });

  final int totalGoals;
  final int completedGoals;
  final double averageProgress;
  final Map<String, int> statusCounts;
  final List<CategoryStat> categories;

  /// Last 12 months, oldest first.
  final List<MonthStat> months;

  /// Cumulative completed goals at the end of each of [months].
  final List<int> cumulativeCompleted;
  final double habitRate;
  final int habitCheckIns;
  final int bestStreak;
  final int booksThisYear;
  final int booksTotal;
  final MonthStat? mostActiveMonth;
  final List<MemoryItem> timeline;

  double get completionRate => totalGoals == 0 ? 0 : completedGoals / totalGoals;

  static StatisticsReport compute(JourneySnapshot s, DateTime today) {
    final goals = s.activeGoals;
    final completed = s.completedGoals;

    final statusCounts = <String, int>{};
    for (final g in goals) {
      statusCounts[g.status.name] = (statusCounts[g.status.name] ?? 0) + 1;
    }

    final categories = <CategoryStat>[
      for (final c in s.categories)
        if (goals.any((g) => g.categoryId == c.id))
          CategoryStat(
            c.name,
            c.color,
            goals.where((g) => g.categoryId == c.id).length,
            goals.where((g) => g.categoryId == c.id && g.isCompleted).length,
          ),
      if (goals.any((g) => s.category(g.categoryId) == null))
        CategoryStat(
          'Uncategorised',
          Colors.grey,
          goals.where((g) => s.category(g.categoryId) == null).length,
          goals.where((g) => s.category(g.categoryId) == null && g.isCompleted).length,
        ),
    ];

    MonthStat monthStat(DateTime month) => MonthStat(
      month,
      goals: completed.where((g) => g.completedAt?.isSameMonth(month) ?? false).length,
      milestones: s.milestones.where((m) => m.completed && (m.completedAt?.isSameMonth(month) ?? false)).length,
      achievements: s.achievements.where((a) => a.achievedOn.isSameMonth(month)).length,
      books: s.books
          .where((b) => b.status == ReadingStatus.finished && (b.finishedAt?.isSameMonth(month) ?? false))
          .length,
    );

    final months = [for (var i = 11; i >= 0; i--) monthStat(DateTime(today.year, today.month - i))];
    final cumulative = [
      for (final m in months)
        completed
            .where((g) => g.completedAt != null && g.completedAt!.isBefore(DateTime(m.month.year, m.month.month + 1)))
            .length,
    ];

    // Most active month over all time.
    final allMonths = <String, DateTime>{};
    void mark(DateTime? d) {
      if (d != null) allMonths['${d.year}-${d.month}'] = DateTime(d.year, d.month);
    }

    for (final g in completed) {
      mark(g.completedAt);
    }
    for (final m in s.milestones.where((m) => m.completed)) {
      mark(m.completedAt);
    }
    for (final a in s.achievements) {
      mark(a.achievedOn);
    }
    for (final b in s.books) {
      mark(b.finishedAt);
    }
    MonthStat? best;
    for (final month in allMonths.values) {
      final stat = monthStat(month);
      if (stat.total > 0 && (best == null || stat.total > best.total)) best = stat;
    }

    final activeHabits = s.habits.where((h) => !h.archived).toList();
    final habitStats = [for (final h in s.habits) HabitStats(h, s.habitLogs[h.id] ?? const {}, today: today)];
    final activeStats = habitStats.where((st) => !st.habit.archived).toList();

    return StatisticsReport(
      totalGoals: goals.length,
      completedGoals: goals.where((g) => g.isCompleted).length,
      averageProgress: goals.isEmpty ? 0 : goals.fold<int>(0, (a, g) => a + g.progress) / (goals.length * 100),
      statusCounts: statusCounts,
      categories: categories,
      months: months,
      cumulativeCompleted: cumulative,
      habitRate: activeHabits.isEmpty
          ? 0
          : activeStats.map((st) => st.completionRate()).reduce((a, b) => a + b) / activeStats.length,
      habitCheckIns: s.habitLogs.values.fold(0, (a, set) => a + set.length),
      bestStreak: habitStats.fold(0, (a, st) => st.longestStreak > a ? st.longestStreak : a),
      booksThisYear: s.books
          .where((b) => b.finishedAt?.year == today.year && b.status == ReadingStatus.finished)
          .length,
      booksTotal: s.books.where((b) => b.status == ReadingStatus.finished).length,
      mostActiveMonth: best,
      timeline: MemoryItem.fromSnapshot(s),
    );
  }

  @override
  List<Object?> get props => [
    totalGoals,
    completedGoals,
    averageProgress,
    statusCounts,
    categories,
    months,
    cumulativeCompleted,
    habitRate,
    habitCheckIns,
    bestStreak,
    booksThisYear,
    booksTotal,
    mostActiveMonth,
    timeline,
  ];
}
