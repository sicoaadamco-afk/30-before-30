import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../models/achievement.dart';
import '../repository/achievement_repository.dart';

class AchievementsState extends Equatable {
  const AchievementsState({this.status = ViewStatus.initial, this.items = const [], this.error});

  final ViewStatus status;
  final List<Achievement> items;
  final String? error;

  Achievement? byId(String id) => items.where((a) => a.id == id).firstOrNull;

  AchievementsState copyWith({ViewStatus? status, List<Achievement>? items, String? error}) =>
      AchievementsState(status: status ?? this.status, items: items ?? this.items, error: error);

  @override
  List<Object?> get props => [status, items, error];
}

/// "Unplanned Achievements": spontaneous wins that were never on the list.
class AchievementsCubit extends Cubit<AchievementsState> with BusRefresh<AchievementsState> {
  AchievementsCubit(this._repository, DataChangeBus bus) : super(const AchievementsState()) {
    refreshOn(bus, {DataScope.achievements}, load);
  }

  final AchievementRepository _repository;

  Future<void> load() async {
    if (state.items.isEmpty) emit(state.copyWith(status: ViewStatus.loading));
    try {
      emit(state.copyWith(status: ViewStatus.ready, items: await _repository.getAchievements()));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load your moments'));
    }
  }

  Future<Result<Achievement>> save(Achievement a) => guard(() => _repository.saveAchievement(a));
  Future<Result<void>> delete(String id) => guard(() => _repository.deleteAchievement(id));
}
