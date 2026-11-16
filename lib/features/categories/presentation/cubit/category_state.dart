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
    @Default(CategoryType.expense) CategoryType filterType,
    @Default('') String searchQuery,
    String? errorMessage,
  }) = _CategoryState;

  List<Category> get visibleCategories {
    final query = searchQuery.trim().toLowerCase();
    return categories.where((c) {
      if (c.type != filterType) return false;
      if (query.isEmpty) return true;
      return c.name.toLowerCase().contains(query);
    }).toList();
  }

  List<Category> get expenseCategories =>
      categories.where((c) => c.type.isExpense).toList();

  List<Category> get incomeCategories =>
      categories.where((c) => c.type.isIncome).toList();
}
