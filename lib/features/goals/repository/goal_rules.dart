import '../models/goal.dart';
import '../models/goal_status.dart';
import '../models/milestone.dart';

/// Pure business rules for goal progress and status. Kept free of I/O so they
/// are easy to unit test and reuse.
class GoalRules {
  GoalRules._();

  /// Derives progress from milestones when [Goal.autoProgress] is on.
  /// Never auto-completes a goal: finishing is a moment the user chooses.
  static Goal applyMilestones(Goal goal, List<Milestone> milestones) {
    if (!goal.autoProgress || milestones.isEmpty) return goal;
    final done = milestones.where((m) => m.completed).length;
    final progress = ((done / milestones.length) * 100).round();
    var status = goal.status;
    if (status == GoalStatus.notStarted && done > 0) status = GoalStatus.inProgress;
    return goal.copyWith(progress: goal.isCompleted ? 100 : progress, status: status);
  }

  static Goal withStatus(Goal goal, GoalStatus status, DateTime now) {
    if (status == GoalStatus.completed) {
      return goal.copyWith(status: status, progress: 100, completedAt: () => goal.completedAt ?? now);
    }
    var progress = goal.progress;
    if (goal.isCompleted && progress == 100) progress = 90;
    if (status == GoalStatus.notStarted && !goal.autoProgress) progress = 0;
    return goal.copyWith(status: status, progress: progress, completedAt: () => null);
  }

  static Goal withProgress(Goal goal, int progress) {
    final value = progress.clamp(0, 100);
    var status = goal.status;
    if (status == GoalStatus.notStarted && value > 0) status = GoalStatus.inProgress;
    if (status == GoalStatus.inProgress && value == 0) status = GoalStatus.notStarted;
    return goal.copyWith(progress: value, status: status, autoProgress: false);
  }
}
