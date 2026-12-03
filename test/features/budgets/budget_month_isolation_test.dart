import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  test(
    'computeProgress forYear/forMonth does not require changing cubit month',
    () {
      final state = BudgetState(
        year: 2026,
        month: 11,
        budgets: [
          BudgetEntity(
            id: 'b_food',
            categoryId: 'cat_food',
            year: 2026,
            month: 11,
            limitAmount: Money.fromDecimalString('100.00'),
            updatedAt: DateTime.utc(2026, 11, 1),
          ),
        ],
      );

      final octoberExpense = TransactionEntity(
        id: 'tx_oct',
        title: 'Oct coffee',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('20.00'),
        accountId: 'acc_1',
        categoryId: 'cat_food',
        occurredAt: DateTime(2026, 10, 15).toUtc(),
        createdAt: DateTime(2026, 10, 15).toUtc(),
      );
      final novemberExpense = TransactionEntity(
        id: 'tx_nov',
        title: 'Nov coffee',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('30.00'),
        accountId: 'acc_1',
        categoryId: 'cat_food',
        occurredAt: DateTime(2026, 11, 5).toUtc(),
        createdAt: DateTime(2026, 11, 5).toUtc(),
      );

      final novProgress = state.computeProgress(
        [octoberExpense, novemberExpense],
        forYear: 2026,
        forMonth: 11,
      );
      expect(novProgress.single.spentAmount.minorUnits, 3000);

      final octProgress = state.computeProgress(
        [octoberExpense, novemberExpense],
        forYear: 2026,
        forMonth: 10,
      );
      expect(octProgress.single.spentAmount.minorUnits, 2000);
      expect(
        state.totalBudgetedSpent(novProgress).minorUnits,
        state.computeTotalBudgetedSpent([
          octoberExpense,
          novemberExpense,
        ]).minorUnits,
      );
      expect(state.totalBudgetedSpent(octProgress).minorUnits, 2000);

      // Cubit month unchanged conceptually — state.year/month still November.
      expect(state.year, 2026);
      expect(state.month, 11);
    },
  );
}
