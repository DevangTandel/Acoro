import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/domain/services/budget_month_copy.dart';

void main() {
  BudgetEntity budget({
    required int year,
    required int month,
    required String categoryId,
    String amount = '100.00',
  }) {
    return BudgetEntity.createId(
      year: year,
      month: month,
      categoryId: categoryId,
      limitAmount: Money.fromDecimalString(amount),
      updatedAt: DateTime.utc(2026, 1, 1),
    );
  }

  test('planCopies maps categories into target month', () {
    final planned = BudgetMonthCopy.planCopies(
      source: [
        budget(year: 2026, month: 10, categoryId: 'food', amount: '200.00'),
        budget(year: 2026, month: 10, categoryId: 'rent', amount: '1500.00'),
      ],
      existingTarget: const [],
      toYear: 2026,
      toMonth: 11,
      updatedAt: DateTime.utc(2026, 11, 1),
    );

    expect(planned, hasLength(2));
    expect(planned.map((b) => b.id).toSet(), {
      'budget_2026_11_food',
      'budget_2026_11_rent',
    });
    expect(planned.firstWhere((b) => b.categoryId == 'food').limitAmount.minorUnits, 20000);
  });

  test('planCopies skips categories already present unless overwrite', () {
    final skipped = BudgetMonthCopy.planCopies(
      source: [
        budget(year: 2026, month: 10, categoryId: 'food', amount: '200.00'),
        budget(year: 2026, month: 10, categoryId: 'rent', amount: '1500.00'),
      ],
      existingTarget: [
        budget(year: 2026, month: 11, categoryId: 'food', amount: '50.00'),
      ],
      toYear: 2026,
      toMonth: 11,
      overwriteExisting: false,
      updatedAt: DateTime.utc(2026, 11, 1),
    );
    expect(skipped.map((b) => b.categoryId), ['rent']);

    final overwritten = BudgetMonthCopy.planCopies(
      source: [
        budget(year: 2026, month: 10, categoryId: 'food', amount: '200.00'),
      ],
      existingTarget: [
        budget(year: 2026, month: 11, categoryId: 'food', amount: '50.00'),
      ],
      toYear: 2026,
      toMonth: 11,
      overwriteExisting: true,
      updatedAt: DateTime.utc(2026, 11, 1),
    );
    expect(overwritten, hasLength(1));
    expect(overwritten.single.limitAmount.minorUnits, 20000);
  });

  test('previousMonth and nextMonth wrap year boundaries', () {
    expect(BudgetMonthCopy.previousMonth(2026, 1), (2025, 12));
    expect(BudgetMonthCopy.nextMonth(2026, 12), (2027, 1));
  });
}
