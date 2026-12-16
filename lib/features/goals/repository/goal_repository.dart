import '../models/goal.dart';
import '../models/goal_status.dart';
import '../models/milestone.dart';

/// Data access contract for goals and their milestones.
///
/// Presentation code depends on this interface only, so a cloud-synced
/// implementation can be swapped in later without touching UI or cubits.
abstract class GoalRepository {
  Future<List<Goal>> getGoals({bool includeArchived = false});
  Future<Goal?> getGoal(String id);

  /// Inserts or updates [goal] after validating it. Returns the stored goal.
  Future<Goal> saveGoal(Goal goal);
  Future<void> deleteGoal(String id);
  Future<void> reorderGoals(List<String> orderedIds);
  Future<Goal> duplicateGoal(String id);
  Future<void> setArchived(String id, bool archived);
  Future<void> setStatus(String id, GoalStatus status);
  Future<void> setProgress(String id, int progress);
  Future<void> setCategory(String id, String? categoryId);

  Future<List<Milestone>> getMilestones(String goalId);
  Future<List<Milestone>> getAllMilestones();
  Future<Milestone> saveMilestone(Milestone milestone);
  Future<void> deleteMilestone(String id);
  Future<void> toggleMilestone(String id, bool completed);
  Future<void> reorderMilestones(String goalId, List<String> orderedIds);
}
