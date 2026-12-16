import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thirty_before_thirty/features/habits/models/habit.dart';
import 'package:thirty_before_thirty/features/habits/models/habit_stats.dart';

void main() {
  final created = DateTime(2026, 1, 1);
  Habit habit({HabitFrequency frequency = HabitFrequency.daily, List<int> weekdays = const [], int target = 1}) => Habit(
        id: 'h',
        title: 'Read',
        frequency: frequency,
        weekdays: weekdays,
        targetCount: target,
        color: Colors.green,
        createdAt: created,
        updatedAt: created,
      );

  group('daily habits', () {
    final today = DateTime(2026, 3, 10); // Tuesday

    test('counts consecutive days and does not break on an unfinished today', () {
      final stats = HabitStats(habit(), {'2026-03-07', '2026-03-08', '2026-03-09'}, today: today);
      expect(stats.currentStreak, 3);
    });

    test('includes today once it is done', () {
      final stats = HabitStats(habit(), {'2026-03-08', '2026-03-09', '2026-03-10'}, today: today);
      expect(stats.currentStreak, 3);
    });

    test('a missed day resets the current streak but keeps the longest', () {
      final stats = HabitStats(habit(), {'2026-03-01', '2026-03-02', '2026-03-03', '2026-03-04', '2026-03-09'}, today: today);
      expect(stats.currentStreak, 1);
      expect(stats.longestStreak, 4);
    });

    test('rest days on a custom schedule do not break the streak', () {
      // Mon, Wed, Fri only.
      final h = habit(weekdays: [1, 3, 5]);
      final stats = HabitStats(h, {'2026-03-02', '2026-03-04', '2026-03-06', '2026-03-09'}, today: today);
      expect(stats.currentStreak, 4);
    });

    test('completion rate over the window', () {
      final stats = HabitStats(habit(), {'2026-03-09', '2026-03-10'}, today: today);
      expect(stats.completionRate(days: 4), 0.5);
    });
  });

  group('weekly habits', () {
    test('streak counts weeks that met the target', () {
      final h = habit(frequency: HabitFrequency.weekly, target: 2);
      final today = DateTime(2026, 3, 18); // Wednesday, week of Mar 16
      final days = {'2026-03-02', '2026-03-04', '2026-03-09', '2026-03-12', '2026-03-16'};
      final stats = HabitStats(h, days, today: today);
      expect(stats.countInPeriod(today), 1);
      expect(stats.currentStreak, 2, reason: 'current week still in progress');
      expect(stats.isPeriodMet(DateTime(2026, 3, 10)), isTrue);
    });
  });

  test('no history means no streak', () {
    expect(HabitStats(habit(), {}, today: DateTime(2026, 3, 1)).currentStreak, 0);
    expect(HabitStats(habit(), {}, today: DateTime(2026, 3, 1)).longestStreak, 0);
  });
}
