import '../../../core/database/data_change_bus.dart';
import '../../../core/database/db_tables.dart';
import '../../../core/database/sqlite_repository.dart';
import '../../../core/utilities/result.dart';
import '../../../core/utilities/validators.dart';
import '../models/category.dart';
import 'category_repository.dart';

class SqliteCategoryRepository extends SqliteRepository implements CategoryRepository {
  SqliteCategoryRepository(super.database, {super.clock});

  @override
  Future<List<Category>> getCategories() async {
    final rows = await db.query(DbTables.categories, orderBy: 'sort_order ASC, name ASC');
    return rows.map(Category.fromMap).toList();
  }

  @override
  Future<Category> saveCategory(Category category) async {
    Validators.ensure(Validators.requiredText(category.name, field: 'Category name', max: 40));
    final duplicate = await db.query(
      DbTables.categories,
      where: 'LOWER(name) = ? AND id != ?',
      whereArgs: [category.name.trim().toLowerCase(), category.id],
    );
    if (duplicate.isNotEmpty) throw const ValidationException('A category with that name already exists');

    final timestamp = now();
    final existing = await db.query(DbTables.categories, where: 'id = ?', whereArgs: [category.id]);
    late Category stored;
    if (existing.isEmpty) {
      stored = category.copyWith(
        name: category.name.trim(),
        sortOrder: await nextSortOrder(DbTables.categories),
        updatedAt: timestamp,
      );
      await db.insert(DbTables.categories, stored.toMap());
    } else {
      stored = category.copyWith(name: category.name.trim(), updatedAt: timestamp);
      await db.update(DbTables.categories, stored.toMap(), where: 'id = ?', whereArgs: [category.id]);
    }
    notify({DataScope.categories});
    return stored;
  }

  @override
  Future<void> deleteCategory(String id) async {
    // Goals keep existing; their category becomes "Uncategorised" (ON DELETE SET NULL).
    await db.delete(DbTables.categories, where: 'id = ?', whereArgs: [id]);
    notify({DataScope.categories, DataScope.goals, DataScope.achievements, DataScope.templates});
  }

  @override
  Future<void> reorderCategories(List<String> orderedIds) async {
    await writeSortOrder(DbTables.categories, orderedIds);
    notify({DataScope.categories});
  }
}
