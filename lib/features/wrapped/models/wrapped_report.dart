import 'package:equatable/equatable.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utilities/date_x.dart';
import '../../books/models/book.dart';
import '../../habits/models/habit_stats.dart';
import '../../memory_lane/models/memory_item.dart';
import '../../statistics/models/journey_snapshot.dart';

/// A short lesson pulled from a reflection.
class Lesson extends Equatable {
  const Lesson(this.text, this.source);
  final String text;
  final String source;

  @override
  List<Object?> get props => [text, source];
}

/// "Year-End Wrapped": a personal annual report.
class WrappedReport extends Equatable {
  const WrappedReport({
    required this.year,
    required this.goalsCompleted,
    required this.milestonesCompleted,
    required this.achievements,
    required this.journalEntries,
    required this.topMood,
    required this.booksFinished,
    required this.topBook,
    required this.habitCheckIns,
    required this.longestStreak,
    required this.longestStreakHabit,
    required this.busiestMonth,
    required this.busiestMonthCount,
    required this.topCategory,
    required this.favorites,
    required this.lessons,
  });

  final int year;
  final List<MemoryItem> goalsCompleted;
  final int milestonesCompleted;
  final List<MemoryItem> achievements;
  final int journalEntries;
  final Mood? topMood;
  final List<Book> booksFinished;
  final Book? topBook;
  final int habitCheckIns;
  final int longestStreak;
  final String? longestStreakHabit;
  final int? busiestMonth;
  final int busiestMonthCount;
  final String? topCategory;

  /// Highlights with photos or reflections.
  final List<MemoryItem> favorites;
  final List<Lesson> lessons;

  bool get isEmpty =>
      goalsCompleted.isEmpty &&
      achievements.isEmpty &&
      milestonesCompleted == 0 &&
      journalEntries == 0 &&
      booksFinished.isEmpty &&
      habitCheckIns == 0;

  static WrappedReport compute(JourneySnapshot s, int year) {
    bool inYear(DateTime? d) => d != null && d.year == year;
    final memories = MemoryItem.fromSnapshot(s, includeBooks: false).where((m) => inYear(m.date)).toList();
    final goals = memories.where((m) => m.kind == MemoryKind.goal).toList();
    final achievements = memories.where((m) => m.kind == MemoryKind.achievement).toList();
    final journal = s.journal.where((j) => inYear(j.entryDate)).toList();
    final books = s.books.where((b) => b.status == ReadingStatus.finished && inYear(b.finishedAt)).toList();

    // Mood that appears most often.
    final moodCounts = <Mood, int>{};
    for (final j in journal) {
      if (j.mood != null) moodCounts[j.mood!] = (moodCounts[j.mood!] ?? 0) + 1;
    }
    Mood? topMood;
    moodCounts.forEach((mood, count) {
      if (topMood == null || count > moodCounts[topMood]!) topMood = mood;
    });

    Book? topBook;
    for (final b in books) {
      if (b.rating > 0 && (topBook == null || b.rating > topBook.rating)) topBook = b;
    }

    var checkIns = 0;
    var longest = 0;
    String? longestHabit;
    final yearEnd = DateTime(year, 12, 31);
    for (final h in s.habits) {
      final days = (s.habitLogs[h.id] ?? const <String>{}).where((d) => parseDayKey(d).year == year).toSet();
      checkIns += days.length;
      final today = DateTime.now().isBefore(yearEnd) ? DateTime.now() : yearEnd;
      final streak = HabitStats(h, days, today: today).longestStreak;
      if (streak > longest) {
        longest = streak;
        longestHabit = h.title;
      }
    }

    final monthCounts = List.filled(12, 0);
    for (final m in memories) {
      monthCounts[m.date.month - 1]++;
    }
    for (final m in s.milestones.where((m) => m.completed && inYear(m.completedAt))) {
      monthCounts[m.completedAt!.month - 1]++;
    }
    for (final b in books) {
      monthCounts[b.finishedAt!.month - 1]++;
    }
    var busiest = -1;
    for (var i = 0; i < 12; i++) {
      if (monthCounts[i] > 0 && (busiest == -1 || monthCounts[i] > monthCounts[busiest])) busiest = i;
    }

    final categoryCounts = <String, int>{};
    for (final m in memories.where((m) => m.categoryId != null)) {
      categoryCounts[m.categoryId!] = (categoryCounts[m.categoryId!] ?? 0) + 1;
    }
    String? topCategoryId;
    categoryCounts.forEach((id, count) {
      if (topCategoryId == null || count > categoryCounts[topCategoryId]!) topCategoryId = id;
    });

    final lessons = <Lesson>[
      for (final m in memories)
        if (m.reflection.trim().isNotEmpty) Lesson(_firstSentence(m.reflection), m.title),
      for (final j in journal)
        if (j.prompt != null && j.body.trim().isNotEmpty && AppConstants.reflectionPrompts.contains(j.prompt))
          Lesson(_firstSentence(j.body), j.prompt!),
    ];

    return WrappedReport(
      year: year,
      goalsCompleted: goals,
      milestonesCompleted: s.milestones.where((m) => m.completed && inYear(m.completedAt)).length,
      achievements: achievements,
      journalEntries: journal.length,
      topMood: topMood,
      booksFinished: books,
      topBook: topBook,
      habitCheckIns: checkIns,
      longestStreak: longest,
      longestStreakHabit: longestHabit,
      busiestMonth: busiest == -1 ? null : busiest + 1,
      busiestMonthCount: busiest == -1 ? 0 : monthCounts[busiest],
      topCategory: s.category(topCategoryId)?.name,
      favorites: memories.where((m) => m.photos.isNotEmpty || m.reflection.isNotEmpty).take(6).toList(),
      lessons: lessons.take(6).toList(),
    );
  }

  static String _firstSentence(String text) {
    final trimmed = text.trim().replaceAll('\n', ' ');
    final match = RegExp(r'^(.{20,180}?[.!?])(\s|$)').firstMatch(trimmed);
    if (match != null) return match.group(1)!;
    return trimmed.length > 180 ? '${trimmed.substring(0, 177)}…' : trimmed;
  }

  @override
  List<Object?> get props => [
    year,
    goalsCompleted,
    milestonesCompleted,
    achievements,
    journalEntries,
    topMood,
    booksFinished,
    topBook,
    habitCheckIns,
    longestStreak,
    longestStreakHabit,
    busiestMonth,
    busiestMonthCount,
    topCategory,
    favorites,
    lessons,
  ];
}
