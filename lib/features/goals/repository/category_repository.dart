import '../models/category.dart';

abstract class CategoryRepository {
  Future<List<Category>> getCategories();
  Future<Category> saveCategory(Category category);
  Future<void> deleteCategory(String id);
  Future<void> reorderCategories(List<String> orderedIds);
}
