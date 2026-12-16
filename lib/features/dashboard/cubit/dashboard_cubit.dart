import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/date_x.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../../achievements/repository/achievement_repository.dart';
import '../../goals/models/goal_status.dart';
import '../../goals/repository/goal_repository.dart';
import '../../habits/models/habit_stats.dart';
import '../../habits/repository/habit_repository.dart';
import 'dashboard_state.dart';

/// Aggregates everything the home screen shows and refreshes automatically
/// whenever goals, milestones or habits change anywhere in the app.
class DashboardCubit extends Cubit<DashboardState> with BusRefresh<DashboardState> {
  DashboardCubit(this._goals, this._habits, this._achievements, DataChangeBus bus, {Clock? clock})
    : _now = clock ?? DateTime.now,
      super(const DashboardState()) {
    refreshOn(bus, {
      DataScope.goals,
      DataScope.milestones,
      DataScope.habits,
      DataScope.habitLogs,
      DataScope.achievements,
    }, load);
  }

  final GoalRepository _goals;
  final HabitRepository _habits;
  final AchievementRepository _achievements;
  final Clock _now;

  static const upcomingWindowDays = 60;

  Future<void> load() async {
    if (state.status == ViewStatus.initial) emit(const DashboardState(status: ViewStatus.loading));
    try {
      final today = _now().dateOnly;
      final goals = await _goals.getGoals();
      final milestones = await _goals.getAllMilestones();
      final goalIds = {for (final g in goals) g.id: g};

      int count(GoalStatus s) => goals.where((g) => g.status == s).length;
      final average = goals.isEmpty ? 0.0 : goals.fold<int>(0, (sum, g) => sum + g.progress) / (goals.length * 100);

      final horizon = today.add(const Duration(days: upcomingWindowDays));
      bool inWindow(DateTime d) => !d.isBefore(today) && !d.isAfter(horizon);
      final upcoming = <UpcomingItem>[
        for (final g in goals)
          if (g.targetDate != null && !g.isCompleted && inWindow(g.targetDate!))
            UpcomingItem(title: g.title, date: g.targetDate!, goalId: g.id),
        for (final m in milestones)
          if (m.targetDate != null && !m.completed && goalIds.containsKey(m.goalId) && inWindow(m.targetDate!))
            UpcomingItem(
              title: '${m.title} · ${goalIds[m.goalId]!.title}',
              date: m.targetDate!,
              goalId: m.goalId,
              isMilestone: true,
            ),
      ]..sort((a, b) => a.date.compareTo(b.date));

      final recent = [...goals]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

      final habits = await _habits.getHabits();
      final logs = await _habits.getLogs();
      final habitsToday = <HabitToday>[];
      for (final h in habits.where((h) => h.isScheduledOn(today))) {
        final days = logs.where((l) => l.habitId == h.id).map((l) => l.day).toSet();
        final stats = HabitStats(h, days, today: today);
        habitsToday.add(HabitToday(h, stats.isDoneOn(today), stats.currentStreak));
      }

      emit(
        DashboardState(
          status: ViewStatus.ready,
          goals: goals,
          completed: count(GoalStatus.completed),
          inProgress: count(GoalStatus.inProgress),
          notStarted: count(GoalStatus.notStarted),
          onHold: count(GoalStatus.onHold),
          averageProgress: average,
          recent: recent.take(5).toList(),
          upcoming: upcoming.take(6).toList(),
          habitsToday: habitsToday,
          unplannedCount: (await _achievements.getAchievements()).length,
        ),
      );
    } catch (_) {
      emit(const DashboardState(status: ViewStatus.failure, error: 'Could not load your dashboard'));
    }
  }

  Future<Result<void>> toggleHabitToday(HabitToday item) =>
      guard(() => _habits.setDone(item.habit.id, _now(), !item.done));
}
