import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../../journal/models/journal_entry.dart';
import '../../journal/repository/journal_repository.dart';
import '../../templates/models/goal_template.dart';
import '../../templates/repository/template_repository.dart';
import '../models/goal.dart';
import '../models/goal_status.dart';
import '../models/milestone.dart';
import '../repository/goal_repository.dart';

class GoalDetailState extends Equatable {
  const GoalDetailState({
    this.status = ViewStatus.initial,
    this.goal,
    this.milestones = const [],
    this.reflections = const [],
    this.error,
  });

  final ViewStatus status;
  final Goal? goal;
  final List<Milestone> milestones;
  final List<JournalEntry> reflections;
  final String? error;

  int get completedMilestones => milestones.where((m) => m.completed).length;

  GoalDetailState copyWith({
    ViewStatus? status,
    Goal? goal,
    List<Milestone>? milestones,
    List<JournalEntry>? reflections,
    String? error,
  }) => GoalDetailState(
    status: status ?? this.status,
    goal: goal ?? this.goal,
    milestones: milestones ?? this.milestones,
    reflections: reflections ?? this.reflections,
    error: error,
  );

  @override
  List<Object?> get props => [status, goal, milestones, reflections, error];
}

/// State for a single goal's detail page, including its milestones and
/// goal-specific journal reflections.
class GoalDetailCubit extends Cubit<GoalDetailState> with BusRefresh<GoalDetailState> {
  GoalDetailCubit(this.goalId, this._goals, this._journal, this._templates, DataChangeBus bus)
    : super(const GoalDetailState()) {
    refreshOn(bus, {DataScope.goals, DataScope.milestones, DataScope.journal}, load);
  }

  final String goalId;
  final GoalRepository _goals;
  final JournalRepository _journal;
  final TemplateRepository _templates;

  Future<void> load() async {
    if (state.goal == null) emit(state.copyWith(status: ViewStatus.loading));
    try {
      final goal = await _goals.getGoal(goalId);
      if (goal == null) {
        emit(const GoalDetailState(status: ViewStatus.failure, error: 'This goal was deleted.'));
        return;
      }
      emit(
        GoalDetailState(
          status: ViewStatus.ready,
          goal: goal,
          milestones: await _goals.getMilestones(goalId),
          reflections: await _journal.getEntriesForGoal(goalId),
        ),
      );
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load this goal'));
    }
  }

  Future<Result<void>> toggleMilestone(Milestone m) => guard(() => _goals.toggleMilestone(m.id, !m.completed));

  Future<Result<Milestone>> saveMilestone({
    String? id,
    required String title,
    String description = '',
    DateTime? targetDate,
    String notes = '',
  }) {
    final now = DateTime.now();
    final existing = id == null ? null : state.milestones.where((m) => m.id == id).firstOrNull;
    final milestone =
        (existing ?? Milestone(id: IdGenerator.next(), goalId: goalId, title: title, createdAt: now, updatedAt: now))
            .copyWith(
              title: title.trim(),
              description: description.trim(),
              targetDate: () => targetDate,
              notes: notes.trim(),
            );
    return guard(() => _goals.saveMilestone(milestone));
  }

  Future<Result<void>> deleteMilestone(String id) => guard(() => _goals.deleteMilestone(id));

  Future<void> reorderMilestones(int oldIndex, int newIndex) async {
    final list = [...state.milestones];
    list.insert(newIndex, list.removeAt(oldIndex));
    emit(state.copyWith(milestones: list));
    await guard(() => _goals.reorderMilestones(goalId, list.map((m) => m.id).toList()));
  }

  Future<Result<void>> setStatus(GoalStatus status) => guard(() => _goals.setStatus(goalId, status));

  Future<Result<void>> setProgress(int progress) => guard(() => _goals.setProgress(goalId, progress));

  /// Marks the goal completed and stores an optional reflection.
  Future<Result<void>> complete({String reflection = '', DateTime? completedOn}) => guard(() async {
    await _goals.setStatus(goalId, GoalStatus.completed);
    final goal = await _goals.getGoal(goalId);
    if (goal == null) return;
    await _goals.saveGoal(
      goal.copyWith(
        reflection: reflection.trim().isEmpty ? goal.reflection : reflection.trim(),
        completedAt: () => completedOn ?? goal.completedAt,
      ),
    );
  });

  Future<Result<Goal>> updateGoal(Goal Function(Goal goal) change) => guard(() async {
    final goal = await _goals.getGoal(goalId);
    if (goal == null) throw const AppException('This goal was deleted.');
    return _goals.saveGoal(change(goal));
  });

  Future<Result<GoalTemplate>> saveAsTemplate({String? name}) =>
      guard(() => _templates.createFromGoal(goalId, name: name));
}
