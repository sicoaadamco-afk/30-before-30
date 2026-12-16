import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../../goals/models/goal.dart';
import '../models/goal_template.dart';
import '../repository/template_repository.dart';

class TemplatesState extends Equatable {
  const TemplatesState({this.status = ViewStatus.initial, this.templates = const [], this.error});

  final ViewStatus status;
  final List<GoalTemplate> templates;
  final String? error;

  GoalTemplate? byId(String id) => templates.where((t) => t.id == id).firstOrNull;

  TemplatesState copyWith({ViewStatus? status, List<GoalTemplate>? templates, String? error}) =>
      TemplatesState(status: status ?? this.status, templates: templates ?? this.templates, error: error);

  @override
  List<Object?> get props => [status, templates, error];
}

class TemplatesCubit extends Cubit<TemplatesState> with BusRefresh<TemplatesState> {
  TemplatesCubit(this._repository, DataChangeBus bus) : super(const TemplatesState()) {
    refreshOn(bus, {DataScope.templates}, load);
  }

  final TemplateRepository _repository;

  Future<void> load() async {
    if (state.templates.isEmpty) emit(state.copyWith(status: ViewStatus.loading));
    try {
      emit(state.copyWith(status: ViewStatus.ready, templates: await _repository.getTemplates()));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load templates'));
    }
  }

  Future<Result<GoalTemplate>> save(GoalTemplate t) => guard(() => _repository.saveTemplate(t));
  Future<Result<void>> delete(String id) => guard(() => _repository.deleteTemplate(id));
  Future<Result<Goal>> createGoal(String templateId, {DateTime? startDate}) =>
      guard(() => _repository.createGoalFromTemplate(templateId, startDate: startDate));
}
