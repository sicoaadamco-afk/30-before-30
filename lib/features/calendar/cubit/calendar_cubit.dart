import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/date_x.dart';
import '../../../core/utilities/view_status.dart';
import '../../statistics/models/journey_snapshot.dart';
import '../../statistics/repository/journey_loader.dart';
import '../models/calendar_event.dart';

enum CalendarViewMode { month, year }

class CalendarState extends Equatable {
  const CalendarState({
    this.status = ViewStatus.initial,
    required this.focused,
    required this.selected,
    this.mode = CalendarViewMode.month,
    this.events = const {},
    this.hiddenTypes = const {},
    this.error,
  });

  final ViewStatus status;
  final DateTime focused;
  final DateTime selected;
  final CalendarViewMode mode;

  /// Day key -> events on that day.
  final Map<String, List<CalendarEvent>> events;
  final Set<CalendarEventType> hiddenTypes;
  final String? error;

  List<CalendarEvent> eventsOn(DateTime day) =>
      (events[day.dayKey] ?? const []).where((e) => !hiddenTypes.contains(e.type)).toList();

  int countInMonth(int year, int month) => events.entries
      .where((e) {
        final d = parseDayKey(e.key);
        return d.year == year && d.month == month;
      })
      .fold(0, (sum, e) => sum + e.value.where((ev) => !hiddenTypes.contains(ev.type)).length);

  CalendarState copyWith({
    ViewStatus? status,
    DateTime? focused,
    DateTime? selected,
    CalendarViewMode? mode,
    Map<String, List<CalendarEvent>>? events,
    Set<CalendarEventType>? hiddenTypes,
    String? error,
  }) => CalendarState(
    status: status ?? this.status,
    focused: focused ?? this.focused,
    selected: selected ?? this.selected,
    mode: mode ?? this.mode,
    events: events ?? this.events,
    hiddenTypes: hiddenTypes ?? this.hiddenTypes,
    error: error,
  );

  @override
  List<Object?> get props => [status, focused, selected, mode, events, hiddenTypes, error];
}

class CalendarCubit extends Cubit<CalendarState> with BusRefresh<CalendarState> {
  CalendarCubit(this._loader, DataChangeBus bus, {Clock? clock})
    : super(
        CalendarState(focused: (clock ?? DateTime.now)().startOfMonth, selected: (clock ?? DateTime.now)().dateOnly),
      ) {
    refreshOn(bus, DataScope.values.toSet()..remove(DataScope.settings), load);
  }

  final JourneyLoader _loader;

  Future<void> load() async {
    if (state.status == ViewStatus.initial) emit(state.copyWith(status: ViewStatus.loading));
    try {
      emit(state.copyWith(status: ViewStatus.ready, events: buildEvents(await _loader.load())));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load the calendar'));
    }
  }

  static Map<String, List<CalendarEvent>> buildEvents(JourneySnapshot s) {
    final map = <String, List<CalendarEvent>>{};
    void add(CalendarEvent e) => map.putIfAbsent(e.date.dayKey, () => []).add(e);

    for (final g in s.goals.where((g) => !g.archived)) {
      if (g.targetDate != null && !g.isCompleted) {
        add(CalendarEvent(type: CalendarEventType.goalDeadline, title: g.title, date: g.targetDate!, refId: g.id));
      }
      if (g.completedAt != null && g.isCompleted) {
        add(CalendarEvent(type: CalendarEventType.goalCompleted, title: g.title, date: g.completedAt!, refId: g.id));
      }
    }
    for (final m in s.milestones) {
      if (m.targetDate != null) {
        add(CalendarEvent(type: CalendarEventType.milestone, title: m.title, date: m.targetDate!, refId: m.goalId));
      }
    }
    for (final h in s.habits) {
      for (final day in s.habitLogs[h.id] ?? const <String>{}) {
        add(CalendarEvent(type: CalendarEventType.habit, title: h.title, date: parseDayKey(day), refId: h.id));
      }
    }
    for (final j in s.journal) {
      add(CalendarEvent(type: CalendarEventType.journal, title: j.displayTitle, date: j.entryDate, refId: j.id));
    }
    for (final a in s.achievements) {
      add(CalendarEvent(type: CalendarEventType.achievement, title: a.title, date: a.achievedOn, refId: a.id));
    }
    for (final b in s.books) {
      if (b.finishedAt != null) {
        add(CalendarEvent(type: CalendarEventType.book, title: b.title, date: b.finishedAt!, refId: b.id));
      }
    }
    return map;
  }

  void select(DateTime day) => emit(state.copyWith(selected: day.dateOnly, focused: day.startOfMonth));
  void previous() => _shift(-1);
  void next() => _shift(1);

  void _shift(int delta) {
    final f = state.focused;
    final focused = state.mode == CalendarViewMode.month
        ? DateTime(f.year, f.month + delta)
        : DateTime(f.year + delta, f.month);
    emit(state.copyWith(focused: focused));
  }

  void setMode(CalendarViewMode mode) => emit(state.copyWith(mode: mode));

  void openMonth(int year, int month) =>
      emit(state.copyWith(mode: CalendarViewMode.month, focused: DateTime(year, month)));

  void toggleType(CalendarEventType type) {
    final hidden = {...state.hiddenTypes};
    hidden.contains(type) ? hidden.remove(type) : hidden.add(type);
    emit(state.copyWith(hiddenTypes: hidden));
  }

  void goToToday() {
    final now = DateTime.now();
    emit(state.copyWith(focused: now.startOfMonth, selected: now.dateOnly));
  }
}
