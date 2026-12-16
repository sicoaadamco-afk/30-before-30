import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../models/goal.dart';
import '../models/goal_status.dart';
import '../repository/goal_repository.dart';

class GoalsState extends Equatable {
  const GoalsState({
    this.status = ViewStatus.initial,
    this.goals = const [],
    this.statusFilter,
    this.categoryFilter,
    this.query = '',
    this.showArchived = false,
    this.error,
  });

  final ViewStatus status;

  /// All goals including archived ones, in the user's order.
  final List<Goal> goals;
  final GoalStatus? statusFilter;
  final String? categoryFilter;
  final String query;
  final bool showArchived;
  final String? error;

  List<Goal> get active => goals.where((g) => !g.archived).toList();
  List<Goal> get archived => goals.where((g) => g.archived).toList();

  bool get isFiltered => statusFilter != null || categoryFilter != null || query.isNotEmpty;

  List<Goal> get visible {
    final q = query.trim().toLowerCase();
    return (showArchived ? archived : active).where((g) {
      if (statusFilter != null && g.status != statusFilter) return false;
      if (categoryFilter != null && g.categoryId != categoryFilter) return false;
      if (q.isNotEmpty && !g.title.toLowerCase().contains(q) && !g.description.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  GoalsState copyWith({
    ViewStatus? status,
    List<Goal>? goals,
    GoalStatus? Function()? statusFilter,
    String? Function()? categoryFilter,
    String? query,
    bool? showArchived,
    String? error,
  }) => GoalsState(
    status: status ?? this.status,
    goals: goals ?? this.goals,
    statusFilter: statusFilter != null ? statusFilter() : this.statusFilter,
    categoryFilter: categoryFilter != null ? categoryFilter() : this.categoryFilter,
    query: query ?? this.query,
    showArchived: showArchived ?? this.showArchived,
    error: error,
  );

  @override
  List<Object?> get props => [status, goals, statusFilter, categoryFilter, query, showArchived, error];
}

/// Manages the list of goals ("My 30 Things").
class GoalsCubit extends Cubit<GoalsState> with BusRefresh<GoalsState> {
  GoalsCubit(this._repository, DataChangeBus bus) : super(const GoalsState()) {
    refreshOn(bus, {DataScope.goals}, load);
  }

  final GoalRepository _repository;

  Future<void> load() async {
    if (state.goals.isEmpty) emit(state.copyWith(status: ViewStatus.loading));
    try {
      final goals = await _repository.getGoals(includeArchived: true);
      emit(state.copyWith(status: ViewStatus.ready, goals: goals));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load your goals'));
    }
  }

  void setStatusFilter(GoalStatus? status) => emit(state.copyWith(statusFilter: () => status));
  void setCategoryFilter(String? id) => emit(state.copyWith(categoryFilter: () => id));
  void search(String query) => emit(state.copyWith(query: query));
  void toggleArchived() => emit(state.copyWith(showArchived: !state.showArchived));
  void clearFilters() => emit(state.copyWith(statusFilter: () => null, categoryFilter: () => null, query: ''));

  Future<Result<Goal>> save(Goal goal) => guard(() => _repository.saveGoal(goal));
  Future<Result<void>> delete(String id) => guard(() => _repository.deleteGoal(id));
  Future<Result<Goal>> duplicate(String id) => guard(() => _repository.duplicateGoal(id));
  Future<Result<void>> setArchived(String id, bool archived) => guard(() => _repository.setArchived(id, archived));
  Future<Result<void>> setStatus(String id, GoalStatus status) => guard(() => _repository.setStatus(id, status));
  Future<Result<void>> setProgress(String id, int progress) => guard(() => _repository.setProgress(id, progress));
  Future<Result<void>> setCategory(String id, String? categoryId) =>
      guard(() => _repository.setCategory(id, categoryId));

  /// Reorders within the currently visible (unfiltered, active) list.
  Future<void> reorder(int oldIndex, int newIndex) async {
    final active = state.active;
    final moved = active.removeAt(oldIndex);
    active.insert(newIndex, moved);
    final reordered = [for (var i = 0; i < active.length; i++) active[i].copyWith(sortOrder: i), ...state.archived];
    emit(state.copyWith(goals: reordered));
    await guard(() => _repository.reorderGoals(active.map((g) => g.id).toList()));
  }
}
