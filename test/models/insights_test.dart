import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thirty_before_thirty/core/constants/app_constants.dart';
import 'package:thirty_before_thirty/features/achievements/models/achievement.dart';
import 'package:thirty_before_thirty/features/books/models/book.dart';
import 'package:thirty_before_thirty/features/calendar/cubit/calendar_cubit.dart';
import 'package:thirty_before_thirty/features/calendar/models/calendar_event.dart';
import 'package:thirty_before_thirty/features/goals/models/category.dart';
import 'package:thirty_before_thirty/features/goals/models/goal.dart';
import 'package:thirty_before_thirty/features/goals/models/goal_status.dart';
import 'package:thirty_before_thirty/features/journal/models/journal_entry.dart';
import 'package:thirty_before_thirty/features/memory_lane/models/memory_item.dart';
import 'package:thirty_before_thirty/features/statistics/models/journey_snapshot.dart';
import 'package:thirty_before_thirty/features/statistics/models/statistics_report.dart';
import 'package:thirty_before_thirty/features/wrapped/models/wrapped_report.dart';

void main() {
  final t = DateTime(2026, 1, 1);
  final travel = Category(id: 'c1', name: 'Travel', iconKey: 'flight', color: Colors.brown, createdAt: t, updatedAt: t);
  final snapshot = JourneySnapshot(
    categories: [travel],
    goals: [
      Goal(
        id: 'g1',
        title: 'See Batanes',
        categoryId: 'c1',
        status: GoalStatus.completed,
        progress: 100,
        completedAt: DateTime(2026, 5, 20),
        reflection: 'I learned that slowing down is a gift. Also: bring a jacket.',
        createdAt: t,
        updatedAt: t,
      ),
      Goal(id: 'g2', title: 'Run a 10K', status: GoalStatus.inProgress, progress: 50, targetDate: DateTime(2026, 6, 1), createdAt: t, updatedAt: t),
      Goal(id: 'g3', title: 'Learn piano', createdAt: t, updatedAt: t),
    ],
    journal: [
      JournalEntry(id: 'j1', body: 'Good day', mood: Mood.great, entryDate: DateTime(2026, 5, 21), createdAt: t, updatedAt: t),
      JournalEntry(id: 'j2', body: 'Calm', mood: Mood.great, entryDate: DateTime(2026, 5, 22), createdAt: t, updatedAt: t),
    ],
    books: [
      Book(id: 'b1', title: 'Noli Me Tangere', status: ReadingStatus.finished, rating: 5, finishedAt: DateTime(2026, 5, 2), createdAt: t, updatedAt: t),
    ],
    achievements: [
      Achievement(id: 'a1', title: 'Sang at a friend\'s wedding', achievedOn: DateTime(2026, 5, 9), createdAt: t, updatedAt: t),
    ],
  );

  test('statistics report summarises goals, categories and months', () {
    final report = StatisticsReport.compute(snapshot, DateTime(2026, 6, 15));
    expect(report.totalGoals, 3);
    expect(report.completedGoals, 1);
    expect(report.averageProgress, closeTo(0.5, 0.001));
    expect(report.categories.firstWhere((c) => c.name == 'Travel').completed, 1);
    expect(report.categories.any((c) => c.name == 'Uncategorised'), isTrue);
    expect(report.months.last.month, DateTime(2026, 6));
    expect(report.mostActiveMonth!.month, DateTime(2026, 5));
    expect(report.mostActiveMonth!.total, 3);
    expect(report.booksThisYear, 1);
  });

  test('memory lane lists completed goals, unplanned wins and books newest first', () {
    final items = MemoryItem.fromSnapshot(snapshot);
    expect(items.map((i) => i.refId), ['g1', 'a1', 'b1']);
  });

  test('calendar events include deadlines, completions, journal and books', () {
    final events = CalendarCubit.buildEvents(snapshot);
    expect(events['2026-06-01']!.single.type, CalendarEventType.goalDeadline);
    expect(events['2026-05-20']!.single.type, CalendarEventType.goalCompleted);
    expect(events['2026-05-02']!.single.type, CalendarEventType.book);
    expect(events['2026-05-21']!.single.type, CalendarEventType.journal);
  });

  test('year wrapped picks highlights, top mood and lessons', () {
    final wrapped = WrappedReport.compute(snapshot, 2026);
    expect(wrapped.goalsCompleted.single.title, 'See Batanes');
    expect(wrapped.achievements, hasLength(1));
    expect(wrapped.topMood, Mood.great);
    expect(wrapped.topBook?.title, 'Noli Me Tangere');
    expect(wrapped.busiestMonth, 5);
    expect(wrapped.topCategory, 'Travel');
    expect(wrapped.lessons.single.text, 'I learned that slowing down is a gift.');
    expect(WrappedReport.compute(snapshot, 2024).isEmpty, isTrue);
  });
}
