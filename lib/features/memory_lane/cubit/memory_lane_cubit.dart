import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/view_status.dart';
import '../../statistics/repository/journey_loader.dart';
import '../models/memory_item.dart';

class MemoryLaneState extends Equatable {
  const MemoryLaneState({this.status = ViewStatus.initial, this.items = const [], this.kinds = const {}, this.error});

  final ViewStatus status;
  final List<MemoryItem> items;

  /// Kinds to show; empty means all.
  final Set<MemoryKind> kinds;
  final String? error;

  List<MemoryItem> get visible => kinds.isEmpty ? items : items.where((i) => kinds.contains(i.kind)).toList();

  /// Visible items grouped by year, newest year first.
  Map<int, List<MemoryItem>> get byYear {
    final map = <int, List<MemoryItem>>{};
    for (final item in visible) {
      map.putIfAbsent(item.date.year, () => []).add(item);
    }
    return map;
  }

  MemoryLaneState copyWith({ViewStatus? status, List<MemoryItem>? items, Set<MemoryKind>? kinds, String? error}) =>
      MemoryLaneState(
        status: status ?? this.status,
        items: items ?? this.items,
        kinds: kinds ?? this.kinds,
        error: error,
      );

  @override
  List<Object?> get props => [status, items, kinds, error];
}

/// Memory Lane: an automatic timeline of everything accomplished.
class MemoryLaneCubit extends Cubit<MemoryLaneState> with BusRefresh<MemoryLaneState> {
  MemoryLaneCubit(this._loader, DataChangeBus bus) : super(const MemoryLaneState()) {
    refreshOn(bus, {DataScope.goals, DataScope.achievements, DataScope.books}, load);
  }

  final JourneyLoader _loader;

  Future<void> load() async {
    if (state.items.isEmpty) emit(state.copyWith(status: ViewStatus.loading));
    try {
      emit(state.copyWith(status: ViewStatus.ready, items: MemoryItem.fromSnapshot(await _loader.load())));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load Memory Lane'));
    }
  }

  void toggleKind(MemoryKind kind) {
    final kinds = {...state.kinds};
    kinds.contains(kind) ? kinds.remove(kind) : kinds.add(kind);
    emit(state.copyWith(kinds: kinds));
  }
}
