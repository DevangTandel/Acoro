import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';

/// Pure helpers for copying category budgets between calendar months.
class BudgetMonthCopy {
  const BudgetMonthCopy._();

  /// Maps [source] budgets onto [toYear]/[toMonth].
  ///
  /// When [overwriteExisting] is false, categories already present in
  /// [existingTarget] are skipped.
  static List<BudgetEntity> planCopies({
    required List<BudgetEntity> source,
    required List<BudgetEntity> existingTarget,
    required int toYear,
    required int toMonth,
    bool overwriteExisting = false,
    DateTime? updatedAt,
  }) {
    final existingByCategory = {
      for (final b in existingTarget) b.categoryId: b,
    };
    final stamp = updatedAt ?? DateTime.now().toUtc();
    final out = <BudgetEntity>[];

    for (final src in source) {
      if (!overwriteExisting && existingByCategory.containsKey(src.categoryId)) {
        continue;
      }
      out.add(
        BudgetEntity.createId(
          year: toYear,
          month: toMonth,
          categoryId: src.categoryId,
          limitAmount: src.limitAmount,
          updatedAt: stamp,
        ),
      );
    }
    return out;
  }

  static (int year, int month) previousMonth(int year, int month) {
    final d = DateTime(year, month - 1);
    return (d.year, d.month);
  }

  static (int year, int month) nextMonth(int year, int month) {
    final d = DateTime(year, month + 1);
    return (d.year, d.month);
  }
}
