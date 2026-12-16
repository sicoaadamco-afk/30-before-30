import '../../goals/models/goal.dart';
import '../models/goal_template.dart';

abstract class TemplateRepository {
  Future<List<GoalTemplate>> getTemplates();
  Future<GoalTemplate?> getTemplate(String id);
  Future<GoalTemplate> saveTemplate(GoalTemplate template);
  Future<void> deleteTemplate(String id);

  /// Creates a template from an existing goal and its milestones.
  Future<GoalTemplate> createFromGoal(String goalId, {String? name});

  /// Creates a brand new goal (with milestones) from a template.
  Future<Goal> createGoalFromTemplate(String templateId, {DateTime? startDate});
}
