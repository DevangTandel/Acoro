import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';
part 'category.g.dart';

enum CategoryType {
  expense,
  income;

  bool get isExpense => this == CategoryType.expense;
  bool get isIncome => this == CategoryType.income;
}

@freezed
abstract class Category with _$Category {
  const Category._();

  const factory Category({
    required String id,
    required String name,
    required CategoryType type,
    required String iconKey,
    required int colorValue,
    @Default(0) int sortOrder,
    @Default(false) bool isDefault,
    @Default(false) bool isArchived,
  }) = _Category;

  factory Category.fromJson(Map<String, dynamic> json) =>
      _$CategoryFromJson(json);
}
