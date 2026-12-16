import '../../../core/database/data_change_bus.dart';
import '../../../core/database/db_tables.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/date_x.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/validators.dart';
import '../../goals/models/goal.dart';
import '../../goals/models/milestone.dart';
import '../../goals/repository/goal_repository.dart';
import '../models/goal_template.dart';
import 'template_repository.dart';

class SqliteTemplateRepository extends SqliteRepository implements TemplateRepository {
  SqliteTemplateRepository(super.database, this._goals, {super.clock});

  final GoalRepository _goals;

  @override
  Future<List<GoalTemplate>> getTemplates() async {
    final rows = await db.query(DbTables.goalTemplates, orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(GoalTemplate.fromMap).toList();
  }

  @override
  Future<GoalTemplate?> getTemplate(String id) async {
    final rows = await db.query(DbTables.goalTemplates, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : GoalTemplate.fromMap(rows.first);
  }

  @override
  Future<GoalTemplate> saveTemplate(GoalTemplate template) async {
    Validators.ensure(Validators.requiredText(template.name, field: 'Template name', max: 60));
    Validators.ensure(Validators.requiredText(template.title, field: 'Goal title'));
    final timestamp = now();
    final existing = await getTemplate(template.id);
    late GoalTemplate stored;
    if (existing == null) {
      stored = template.copyWith(createdAt: timestamp, updatedAt: timestamp);
      await db.insert(DbTables.goalTemplates, stored.toMap());
    } else {
      stored = template.copyWith(updatedAt: timestamp);
      await db.update(DbTables.goalTemplates, stored.toMap(), where: 'id = ?', whereArgs: [template.id]);
    }
    notify({DataScope.templates});
    return stored;
  }

  @override
  Future<void> deleteTemplate(String id) async {
    await db.delete(DbTables.goalTemplates, where: 'id = ?', whereArgs: [id]);
    notify({DataScope.templates});
  }

  @override
  Future<GoalTemplate> createFromGoal(String goalId, {String? name}) async {
    final goal = await _goals.getGoal(goalId);
    if (goal == null) throw const AppException('That goal no longer exists.');
    final milestones = await _goals.getMilestones(goalId);
    final base = goal.startDate ?? goal.createdAt;
    final timestamp = now();
    return saveTemplate(
      GoalTemplate(
        id: IdGenerator.next(),
        name: (name == null || name.trim().isEmpty) ? goal.title : name.trim(),
        title: goal.title,
        description: goal.description,
        categoryId: goal.categoryId,
        iconKey: goal.iconKey,
        priority: goal.priority,
        milestones: milestones
            .map(
              (m) => TemplateMilestone(
                title: m.title,
                description: m.description,
                offsetDays: m.targetDate == null ? null : daysBetween(base, m.targetDate!),
              ),
            )
            .toList(),
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
    );
  }

  @override
  Future<Goal> createGoalFromTemplate(String templateId, {DateTime? startDate}) async {
    final template = await getTemplate(templateId);
    if (template == null) throw const AppException('That template no longer exists.');
    final start = (startDate ?? now()).dateOnly;
    final timestamp = now();
    final goal = await _goals.saveGoal(
      Goal(
        id: IdGenerator.next(),
        title: template.title,
        description: template.description,
        categoryId: template.categoryId,
        iconKey: template.iconKey,
        priority: template.priority,
        startDate: start,
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
    );
    for (final m in template.milestones) {
      await _goals.saveMilestone(
        Milestone(
          id: IdGenerator.next(),
          goalId: goal.id,
          title: m.title,
          description: m.description,
          targetDate: m.offsetDays == null ? null : start.add(Duration(days: m.offsetDays!)),
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );
    }
    return goal;
  }
}
