import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utilities/view_status.dart';
import '../../statistics/models/journey_snapshot.dart';
import '../../statistics/repository/journey_loader.dart';
import '../models/wrapped_report.dart';

class WrappedState extends Equatable {
  const WrappedState({
    this.status = ViewStatus.initial,
    required this.year,
    this.years = const [],
    this.report,
    this.error,
  });

  final ViewStatus status;
  final int year;

  /// Years that have any data, newest first.
  final List<int> years;
  final WrappedReport? report;
  final String? error;

  WrappedState copyWith({ViewStatus? status, int? year, List<int>? years, WrappedReport? report, String? error}) =>
      WrappedState(
        status: status ?? this.status,
        year: year ?? this.year,
        years: years ?? this.years,
        report: report ?? this.report,
        error: error,
      );

  @override
  List<Object?> get props => [status, year, years, report, error];
}

class WrappedCubit extends Cubit<WrappedState> {
  WrappedCubit(this._loader, {required int year}) : super(WrappedState(year: year));

  final JourneyLoader _loader;
  JourneySnapshot? _snapshot;

  Future<void> load() async {
    emit(state.copyWith(status: ViewStatus.loading));
    try {
      final snapshot = _snapshot = await _loader.load();
      emit(
        state.copyWith(
          status: ViewStatus.ready,
          years: availableYears(snapshot, state.year),
          report: WrappedReport.compute(snapshot, state.year),
        ),
      );
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not build your Wrapped'));
    }
  }

  void selectYear(int year) {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    emit(state.copyWith(year: year, report: WrappedReport.compute(snapshot, year)));
  }

  static List<int> availableYears(JourneySnapshot s, int current) {
    final years = <int>{current};
    for (final g in s.goals) {
      if (g.completedAt != null) years.add(g.completedAt!.year);
    }
    for (final a in s.achievements) {
      years.add(a.achievedOn.year);
    }
    for (final j in s.journal) {
      years.add(j.entryDate.year);
    }
    return years.toList()..sort((a, b) => b.compareTo(a));
  }
}
