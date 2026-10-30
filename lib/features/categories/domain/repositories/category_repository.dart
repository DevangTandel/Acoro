import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';

abstract interface class CategoryRepository {
  Stream<List<Category>> watchCategories({bool includeArchived = false});

  Future<Result<List<Category>>> getCategories({bool includeArchived = false});

  Future<Result<void>> seedDefaultCategoriesIfNeeded();

  Future<Result<Category>> saveCategory(Category category);

  Future<Result<void>> archiveCategory(String categoryId);
}
