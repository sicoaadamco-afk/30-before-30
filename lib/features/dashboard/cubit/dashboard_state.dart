import 'package:equatable/equatable.dart';

import '../../../core/utilities/view_status.dart';
import '../../goals/models/goal.dart';
import '../../habits/models/habit.dart';

/// An upcoming dated item (goal target or milestone).
class UpcomingItem extends Equatable {
  const UpcomingItem({required this.title, required this.date, required this.goalId, this.isMilestone = false});
  final String title;
  final DateTime date;
  final String goalId;
  final bool isMilestone;

  @override
  List<Object?> get props => [title, date, goalId, isMilestone];
}

class HabitToday extends Equatable {
  const HabitToday(this.habit, this.done, this.streak);
  final Habit habit;
  final bool done;
  final int streak;

  @override
  List<Object?> get props => [habit, done, streak];
}

class DashboardState extends Equatable {
  const DashboardState({
    this.status = ViewStatus.initial,
    this.goals = const [],
    this.completed = 0,
    this.inProgress = 0,
    this.notStarted = 0,
    this.onHold = 0,
    this.averageProgress = 0,
    this.recent = const [],
    this.upcoming = const [],
    this.habitsToday = const [],
    this.unplannedCount = 0,
    this.error,
  });

  final ViewStatus status;

  /// Active goals in the user's order (used for the 30-item tracker).
  final List<Goal> goals;
  final int completed;
  final int inProgress;
  final int notStarted;
  final int onHold;

  /// Average progress across active goals, 0..1.
  final double averageProgress;
  final List<Goal> recent;
  final List<UpcomingItem> upcoming;
  final List<HabitToday> habitsToday;
  final int unplannedCount;
  final String? error;

  int get total => goals.length;

  @override
  List<Object?> get props => [
    status,
    goals,
    completed,
    inProgress,
    notStarted,
    onHold,
    averageProgress,
    recent,
    upcoming,
    habitsToday,
    unplannedCount,
    error,
  ];
}
