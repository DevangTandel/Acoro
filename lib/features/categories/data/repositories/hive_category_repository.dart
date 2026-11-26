import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/domain/services/adjustment_categories.dart';

@LazySingleton(as: CategoryRepository)
class HiveCategoryRepository implements CategoryRepository {
  HiveCategoryRepository(this._dbService);

  final HiveDatabaseService _dbService;

  static const List<Category> defaultCategories = [
    Category(
      id: 'cat_food_dining',
      name: 'Food & Dining',
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFEA580C,
      sortOrder: 0,
      isDefault: true,
    ),
    Category(
      id: 'cat_transport',
      name: 'Transport',
      type: CategoryType.expense,
      iconKey: 'directions_car',
      colorValue: 0xFF0D9488,
      sortOrder: 1,
      isDefault: true,
    ),
    Category(
      id: 'cat_shopping',
      name: 'Shopping',
      type: CategoryType.expense,
      iconKey: 'shopping_bag',
      colorValue: 0xFF9333EA,
      sortOrder: 2,
      isDefault: true,
    ),
    Category(
      id: 'cat_housing_rent',
      name: 'Housing & Rent',
      type: CategoryType.expense,
      iconKey: 'home',
      colorValue: 0xFF2563EB,
      sortOrder: 3,
      isDefault: true,
    ),
    Category(
      id: 'cat_utilities',
      name: 'Utilities & Bills',
      type: CategoryType.expense,
      iconKey: 'bolt',
      colorValue: 0xFFD97706,
      sortOrder: 4,
      isDefault: true,
    ),
    Category(
      id: 'cat_healthcare',
      name: 'Healthcare',
      type: CategoryType.expense,
      iconKey: 'medical_services',
      colorValue: 0xFFDC2626,
      sortOrder: 5,
      isDefault: true,
    ),
    Category(
      id: 'cat_salary',
      name: 'Salary',
      type: CategoryType.income,
      iconKey: 'payments',
      colorValue: 0xFF16A34A,
      sortOrder: 0,
      isDefault: true,
    ),
    Category(
      id: 'cat_freelance',
      name: 'Freelance & Side Hustle',
      type: CategoryType.income,
      iconKey: 'work',
      colorValue: 0xFF059669,
      sortOrder: 1,
      isDefault: true,
    ),
    Category(
      id: 'cat_investment_income',
      name: 'Investments & Returns',
      type: CategoryType.income,
      iconKey: 'trending_up',
      colorValue: 0xFF0284C7,
      sortOrder: 2,
      isDefault: true,
    ),
    // Balance-correction categories (used by Accounts → Adjust balance).
    Category(
      id: AdjustmentCategories.expenseId,
      name: AdjustmentCategories.name,
      type: CategoryType.expense,
      iconKey: 'tune',
      colorValue: 0xFF64748B,
      sortOrder: 99,
      isDefault: true,
    ),
    Category(
      id: AdjustmentCategories.incomeId,
      name: AdjustmentCategories.name,
      type: CategoryType.income,
      iconKey: 'tune',
      colorValue: 0xFF64748B,
      sortOrder: 99,
      isDefault: true,
    ),
  ];

  @override
  Stream<List<Category>> watchCategories({bool includeArchived = false}) {
    return Stream<List<Category>>.multi((controller) {
      controller.add(_readCategories(includeArchived: includeArchived));
      final sub = _dbService.categoriesBox.watch().listen(
        (_) => controller.add(_readCategories(includeArchived: includeArchived)),
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<Result<List<Category>>> getCategories({
    bool includeArchived = false,
  }) async {
    try {
      return Result.success(_readCategories(includeArchived: includeArchived));
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to load categories',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> seedDefaultCategoriesIfNeeded() async {
    try {
      final box = _dbService.categoriesBox;

      // Fresh install seeds everything; existing installs only receive built-in
      // defaults they don't have yet (e.g. "Adjustment" added in a later
      // release). Existing records are never overwritten.
      final entries = <String, Map<String, dynamic>>{
        for (final category in defaultCategories)
          if (!box.containsKey(category.id)) category.id: category.toJson(),
      };
      if (entries.isNotEmpty) {
        await box.putAll(entries);
      }
      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to seed default categories',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<Category>> saveCategory(Category category) async {
    final trimmedName = category.name.trim();
    if (trimmedName.isEmpty) {
      return const Result.failure(
        AppFailure.validation(
          message: 'Category name cannot be empty',
          field: 'name',
        ),
      );
    }

    try {
      final normalized = category.copyWith(name: trimmedName);
      await _dbService.categoriesBox.put(normalized.id, normalized.toJson());
      return Result.success(normalized);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to save category',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> archiveCategory(String categoryId) async {
    try {
      final raw = _dbService.categoriesBox.get(categoryId);
      if (raw == null) {
        return const Result.failure(
          AppFailure.notFound(message: 'Category not found'),
        );
      }
      final existing = Category.fromJson(_deepCastMap(raw));
      final archived = existing.copyWith(isArchived: true);
      await _dbService.categoriesBox.put(categoryId, archived.toJson());
      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to archive category',
          error: e,
        ),
      );
    }
  }

  List<Category> _readCategories({required bool includeArchived}) {
    final list = _dbService.categoriesBox.values
        .map((raw) => Category.fromJson(_deepCastMap(raw)))
        .where((c) => includeArchived || !c.isArchived)
        .toList()
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        if (byOrder != 0) return byOrder;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return list;
  }

  Map<String, dynamic> _deepCastMap(Map<dynamic, dynamic> raw) {
    return raw.map((key, value) {
      if (value is Map<dynamic, dynamic>) {
        return MapEntry(key.toString(), _deepCastMap(value));
      }
      return MapEntry(key.toString(), value);
    });
  }
}
