import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/data_change_bus.dart';
import '../../../core/utilities/bus_refresh.dart';
import '../../../core/utilities/id_generator.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/view_status.dart';
import '../models/category.dart';
import '../repository/category_repository.dart';

class CategoriesState extends Equatable {
  const CategoriesState({this.status = ViewStatus.initial, this.categories = const [], this.error});

  final ViewStatus status;
  final List<Category> categories;
  final String? error;

  Category? byId(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  CategoriesState copyWith({ViewStatus? status, List<Category>? categories, String? error}) =>
      CategoriesState(status: status ?? this.status, categories: categories ?? this.categories, error: error);

  @override
  List<Object?> get props => [status, categories, error];
}

class CategoriesCubit extends Cubit<CategoriesState> with BusRefresh<CategoriesState> {
  CategoriesCubit(this._repository, DataChangeBus bus) : super(const CategoriesState()) {
    refreshOn(bus, {DataScope.categories}, load);
  }

  final CategoryRepository _repository;

  Future<void> load() async {
    if (state.categories.isEmpty) emit(state.copyWith(status: ViewStatus.loading));
    try {
      emit(state.copyWith(status: ViewStatus.ready, categories: await _repository.getCategories()));
    } catch (_) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Could not load categories'));
    }
  }

  Future<Result<Category>> create({required String name, required String iconKey, required Color color}) {
    final now = DateTime.now();
    return guard(
      () => _repository.saveCategory(
        Category(id: IdGenerator.next(), name: name, iconKey: iconKey, color: color, createdAt: now, updatedAt: now),
      ),
    );
  }

  Future<Result<Category>> save(Category category) => guard(() => _repository.saveCategory(category));

  Future<Result<void>> delete(String id) => guard(() => _repository.deleteCategory(id));

  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = [...state.categories];
    list.insert(newIndex, list.removeAt(oldIndex));
    emit(state.copyWith(categories: list));
    await guard(() => _repository.reorderCategories(list.map((c) => c.id).toList()));
  }
}
