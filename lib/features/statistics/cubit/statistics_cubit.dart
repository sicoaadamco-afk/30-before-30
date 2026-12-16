import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/view_status.dart';
import '../models/statistics_report.dart';
import '../repository/journey_loader.dart';

class StatisticsState extends Equatable {
  const StatisticsState({this.status = ViewStatus.initial, this.report, this.error});
  final ViewStatus status;
  final StatisticsReport? report;
  final String? error;

  @override
  List<Object?> get props => [status, report, error];
}

class StatisticsCubit extends Cubit<StatisticsState> with BusRefresh<StatisticsState> {
  StatisticsCubit(this._loader, DataChangeBus bus, {Clock? clock})
    : _now = clock ?? DateTime.now,
      super(const StatisticsState()) {
    refreshOn(bus, DataScope.values.toSet()..remove(DataScope.settings), load);
  }

  final JourneyLoader _loader;
  final Clock _now;

  Future<void> load() async {
    if (state.report == null) emit(const StatisticsState(status: ViewStatus.loading));
    try {
      final report = StatisticsReport.compute(await _loader.load(), _now());
      emit(StatisticsState(status: ViewStatus.ready, report: report));
    } catch (_) {
      emit(const StatisticsState(status: ViewStatus.failure, error: 'Could not calculate your statistics'));
    }
  }
}
