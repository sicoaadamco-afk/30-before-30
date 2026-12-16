import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/data_change_bus.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../models/journal_entry.dart';
import '../repository/journal_repository.dart';

enum JournalKind { all, daily, reflections }

class JournalState extends Equatable {
  const JournalState({
    this.status = ViewStatus.initial,
    this.entries = const [],
    this.query = '',
    this.mood,
    this.kind = JournalKind.all,
    this.error,
  });

  final ViewStatus status;
  final List<JournalEntry> entries;
  final String query;
  final Mood? mood;
  final JournalKind kind;
  final String? error;

  bool get isFiltered => query.isNotEmpty || mood != null || kind != JournalKind.all;

  List<JournalEntry> get visible {
    final q = query.trim().toLowerCase();
    return entries.where((e) {
      if (mood != null && e.mood != mood) return false;
      if (kind == JournalKind.daily && e.isReflection) return false;
      if (kind == JournalKind.reflections && !e.isReflection) return false;
      if (q.isNotEmpty &&
          !e.title.toLowerCase().contains(q) &&
          !e.body.toLowerCase().contains(q) &&
          !(e.prompt ?? '').toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  JournalState copyWith({
    ViewStatus? status,
    List<JournalEntry>? entries,
    String? query,
    Mood? Function()? mood,
    JournalKind? kind,
    String? error,
  }) => JournalState(
    status: status ?? this.status,
    entries: entries ?? this.entries,
    query: query ?? this.query,
    mood: mood != null ? mood() : this.mood,
    kind: kind ?? this.kind,
    error: error,
  );

  @override
  List<Object?> get props => [status, entries, query, mood, kind, error];
}

class JournalCubit extends Cubit<JournalState> with BusRefresh<JournalState> {
  JournalCubit(this._repository, DataChangeBus bus) : super(const JournalState()) {
    refreshOn(bus, {DataScope.journal}, load);
  }

  final JournalRepository _repository;

  Future<void> load() async {
    if (state.entries.isEmpty) emit(state.copyWith(status: ViewStatus.loading));
    try {
      emit(state.copyWith(status: ViewStatus.ready, entries: await _repository.getEntries()));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load your journal'));
    }
  }

  void search(String query) => emit(state.copyWith(query: query));
  void filterMood(Mood? mood) => emit(state.copyWith(mood: () => mood));
  void filterKind(JournalKind kind) => emit(state.copyWith(kind: kind));

  Future<Result<JournalEntry>> save(JournalEntry entry) => guard(() => _repository.saveEntry(entry));
  Future<Result<void>> delete(String id) => guard(() => _repository.deleteEntry(id));
}
