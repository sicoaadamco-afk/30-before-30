import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/formatters.dart';
import '../models/app_settings.dart';
import '../repository/settings_repository.dart';
import '../services/reminder_scheduler.dart';

/// App-wide preferences. The state *is* the immutable [AppSettings].
class SettingsCubit extends Cubit<AppSettings> with BusRefresh<AppSettings> {
  SettingsCubit(this._repository, DataChangeBus bus, {this._scheduler}) : super(_repository.load()) {
    refreshOn(bus, {DataScope.settings}, () async {
      final latest = _repository.load();
      if (latest != state) emit(latest);
    });
  }

  final SettingsRepository _repository;
  final ReminderScheduler? _scheduler;

  AppFormatters get formatters => AppFormatters(datePattern: state.datePattern, currencyCode: state.currencyCode);

  Future<void> update(AppSettings Function(AppSettings current) change) async {
    final previous = state;
    final next = change(state);
    if (next == previous) return;
    emit(next);
    await _repository.save(next);
    final remindersChanged =
        previous.remindersEnabled != next.remindersEnabled ||
        previous.journalReminder != next.journalReminder ||
        previous.deadlineReminderDays != next.deadlineReminderDays ||
        previous.disabledModules != next.disabledModules;
    if (remindersChanged) await _scheduler?.sync();
  }

  Future<void> toggleModule(AppModule module, bool enabled) => update((s) {
    final modules = {...s.disabledModules};
    enabled ? modules.remove(module) : modules.add(module);
    return s.copyWith(disabledModules: modules);
  });

  Future<void> toggleDashboardWidget(DashboardWidgetType type, bool visible) => update((s) {
    final widgets = [...s.dashboardWidgets];
    if (visible && !widgets.contains(type)) widgets.add(type);
    if (!visible) widgets.remove(type);
    return s.copyWith(dashboardWidgets: widgets);
  });

  Future<void> reorderDashboardWidgets(int oldIndex, int newIndex) => update((s) {
    final widgets = [...s.dashboardWidgets];
    widgets.insert(newIndex, widgets.removeAt(oldIndex));
    return s.copyWith(dashboardWidgets: widgets);
  });
}
