import '../../../core/utilities/date_x.dart';
import 'habit.dart';

/// Pure streak / completion calculations for a habit.
class HabitStats {
  HabitStats(this.habit, Set<String> completedDays, {DateTime? today})
    : _days = completedDays,
      today = (today ?? DateTime.now()).dateOnly;

  final Habit habit;
  final Set<String> _days;
  final DateTime today;

  bool isDoneOn(DateTime day) => _days.contains(day.dayKey);

  int get totalCompletions => _days.length;

  /// Completions inside the period (week / month) containing [day].
  int countInPeriod(DateTime day) {
    final start = _periodStart(day);
    final end = _nextPeriodStart(start);
    return _days.where((key) {
      final d = parseDayKey(key);
      return !d.isBefore(start) && d.isBefore(end);
    }).length;
  }

  bool isPeriodMet(DateTime day) =>
      habit.frequency == HabitFrequency.daily ? isDoneOn(day) : countInPeriod(day) >= habit.targetCount;

  DateTime _periodStart(DateTime day) => switch (habit.frequency) {
    HabitFrequency.daily => day.dateOnly,
    HabitFrequency.weekly => day.startOfWeek,
    HabitFrequency.monthly => day.startOfMonth,
  };

  DateTime _nextPeriodStart(DateTime start) => switch (habit.frequency) {
    HabitFrequency.daily => DateTime(start.year, start.month, start.day + 1),
    HabitFrequency.weekly => DateTime(start.year, start.month, start.day + 7),
    HabitFrequency.monthly => DateTime(start.year, start.month + 1),
  };

  DateTime _previousPeriodStart(DateTime start) => switch (habit.frequency) {
    HabitFrequency.daily => DateTime(start.year, start.month, start.day - 1),
    HabitFrequency.weekly => DateTime(start.year, start.month, start.day - 7),
    HabitFrequency.monthly => DateTime(start.year, start.month - 1),
  };

  /// Consecutive completed periods ending today. The current period does not
  /// break the streak while it is still in progress.
  int get currentStreak {
    final earliest = _earliestDay;
    if (earliest == null) return 0;
    var cursor = _periodStart(today);
    var streak = 0;
    if (_isScheduled(cursor) && isPeriodMet(cursor)) streak++;
    cursor = _previousPeriodStart(cursor);
    var guard = 0;
    while (!cursor.isBefore(_periodStart(earliest)) && guard++ < 3660) {
      if (_isScheduled(cursor)) {
        if (!isPeriodMet(cursor)) break;
        streak++;
      }
      cursor = _previousPeriodStart(cursor);
    }
    return streak;
  }

  bool _isScheduled(DateTime periodStart) =>
      habit.frequency != HabitFrequency.daily || habit.isScheduledOn(periodStart);

  DateTime? get _earliestDay {
    if (_days.isEmpty) return null;
    return _days.map(parseDayKey).reduce((a, b) => a.isBefore(b) ? a : b);
  }

  /// Longest run of consecutive completed periods.
  int get longestStreak {
    if (_days.isEmpty) return 0;
    final sorted = _days.map(parseDayKey).toList()..sort();
    var cursor = _periodStart(sorted.first);
    final end = _periodStart(today);
    var best = 0;
    var run = 0;
    var guard = 0;
    while (!cursor.isAfter(end) && guard++ < 3660) {
      if (_isScheduled(cursor)) {
        if (isPeriodMet(cursor)) {
          run++;
          if (run > best) best = run;
        } else if (!(cursor == end)) {
          run = 0;
        }
      }
      cursor = _nextPeriodStart(cursor);
    }
    return best;
  }

  /// Completion rate across the last [days] days (0..1).
  double completionRate({int days = 30}) {
    final start = today.subtract(Duration(days: days - 1));
    // Count from when the habit began: its creation or its first check-in.
    final earliest = _earliestDay;
    var began = habit.createdAt.dateOnly;
    if (earliest != null && earliest.isBefore(began)) began = earliest;
    final from = began.isAfter(start) ? began : start;
    switch (habit.frequency) {
      case HabitFrequency.daily:
        var expected = 0;
        var done = 0;
        for (var d = from; !d.isAfter(today); d = DateTime(d.year, d.month, d.day + 1)) {
          if (!habit.isScheduledOn(d)) continue;
          expected++;
          if (isDoneOn(d)) done++;
        }
        return expected == 0 ? 0 : done / expected;
      case HabitFrequency.weekly:
      case HabitFrequency.monthly:
        var expected = 0;
        var achieved = 0;
        for (var p = _periodStart(from); !p.isAfter(today); p = _nextPeriodStart(p)) {
          expected += habit.targetCount;
          achieved += countInPeriod(p).clamp(0, habit.targetCount);
        }
        return expected == 0 ? 0 : achieved / expected;
    }
  }
}
