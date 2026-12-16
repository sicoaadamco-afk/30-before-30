import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../../settings/services/reminder_scheduler.dart';
import '../models/habit.dart';
import '../models/habit_stats.dart';
import '../repository/habit_repository.dart';

class HabitsState extends Equatable {
  const HabitsState({
    this.status = ViewStatus.initial,
    this.habits = const [],
    this.logs = const {},
    required this.today,
    this.error,
  });

  final ViewStatus status;
  final List<Habit> habits;

  /// habitId -> set of `yyyy-MM-dd` completion days.
  final Map<String, Set<String>> logs;
  final DateTime today;
  final String? error;

  List<Habit> get active => habits.where((h) => !h.archived).toList();
  List<Habit> get archived => habits.where((h) => h.archived).toList();

  Habit? byId(String id) => habits.where((h) => h.id == id).firstOrNull;

  HabitStats statsFor(Habit habit) => HabitStats(habit, logs[habit.id] ?? const {}, today: today);

  /// Average 30-day completion rate across active habits (0..1).
  double get overallRate {
    final list = active;
    if (list.isEmpty) return 0;
    return list.map((h) => statsFor(h).completionRate()).reduce((a, b) => a + b) / list.length;
  }

  HabitsState copyWith({
    ViewStatus? status,
    List<Habit>? habits,
    Map<String, Set<String>>? logs,
    DateTime? today,
    String? error,
  }) => HabitsState(
    status: status ?? this.status,
    habits: habits ?? this.habits,
    logs: logs ?? this.logs,
    today: today ?? this.today,
    error: error,
  );

  @override
  List<Object?> get props => [status, habits, logs, today, error];
}

class HabitsCubit extends Cubit<HabitsState> with BusRefresh<HabitsState> {
  HabitsCubit(this._repository, DataChangeBus bus, {this._scheduler, Clock? clock})
    : _now = clock ?? DateTime.now,
      super(HabitsState(today: (clock ?? DateTime.now)())) {
    refreshOn(bus, {DataScope.habits, DataScope.habitLogs}, load);
  }

  final HabitRepository _repository;
  final ReminderScheduler? _scheduler;
  final Clock _now;

  Future<void> load() async {
    if (state.habits.isEmpty) emit(state.copyWith(status: ViewStatus.loading));
    try {
      final habits = await _repository.getHabits(includeArchived: true);
      final logs = <String, Set<String>>{};
      for (final log in await _repository.getLogs()) {
        logs.putIfAbsent(log.habitId, () => <String>{}).add(log.day);
      }
      emit(state.copyWith(status: ViewStatus.ready, habits: habits, logs: logs, today: _now()));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load your habits'));
    }
  }

  Future<Result<Habit>> save(Habit habit) async {
    final result = await guard(() => _repository.saveHabit(habit));
    if (result.isSuccess) await _scheduler?.sync();
    return result;
  }

  Future<Result<void>> delete(String id) async {
    final result = await guard(() => _repository.deleteHabit(id));
    if (result.isSuccess) await _scheduler?.sync();
    return result;
  }

  Future<Result<void>> setArchived(String id, bool archived) async {
    final result = await guard(() => _repository.setArchived(id, archived));
    if (result.isSuccess) await _scheduler?.sync();
    return result;
  }

  Future<Result<void>> toggle(String habitId, DateTime day) {
    final done = state.logs[habitId]?.contains(_key(day)) ?? false;
    return guard(() => _repository.setDone(habitId, day, !done));
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = state.active;
    list.insert(newIndex, list.removeAt(oldIndex));
    emit(state.copyWith(habits: [...list, ...state.archived]));
    await guard(() => _repository.reorderHabits(list.map((h) => h.id).toList()));
  }

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
