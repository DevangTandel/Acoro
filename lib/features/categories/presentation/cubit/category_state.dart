import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';

part 'category_state.freezed.dart';

enum CategoryStatus { initial, loading, loaded, failure }

@freezed
abstract class CategoryState with _$CategoryState {
  const CategoryState._();

  const factory CategoryState({
    @Default(CategoryStatus.initial) CategoryStatus status,
    @Default(<Category>[]) List<Category> categories,
    CategoryType? filterType,
    String? errorMessage,
  }) = _CategoryState;

  List<Category> get visibleCategories {
    if (filterType == null) return categories;
    return categories.where((c) => c.type == filterType).toList();
  }

  List<Category> get expenseCategories =>
      categories.where((c) => c.type.isExpense).toList();

  List<Category> get incomeCategories =>
      categories.where((c) => c.type.isIncome).toList();
}
