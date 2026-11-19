import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/local_calendar.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  group('LocalCalendar', () {
    test('yearMonth uses local calendar components', () {
      final local = DateTime(2026, 11, 1, 0, 30);
      final asUtc = local.toUtc();
      final (y, m) = LocalCalendar.yearMonth(asUtc);
      expect(y, local.year);
      expect(m, local.month);
    });

    test('isInLocalMonth agrees for stored UTC instants', () {
      final local = DateTime(2026, 11, 1, 1, 0);
      final storedUtc = local.toUtc();
      expect(
        LocalCalendar.isInLocalMonth(storedUtc, 2026, 11),
        isTrue,
      );
    });

    test('localMonthUtcRange covers local month only', () {
      final (start, end) = LocalCalendar.localMonthUtcRange(2026, 11);
      expect(start.isBefore(end), isTrue);
      final mid = DateTime(2026, 11, 15).toUtc();
      expect(!mid.isBefore(start) && mid.isBefore(end), isTrue);
    });
  });

  group('Home + Budgets same local month', () {
    test('boundary expense counts in same month on both surfaces', () {
      // Construct a local Nov 1 morning, store as UTC like the app does.
      final localNov1 = DateTime(2026, 11, 1, 0, 30);
      final occurredAtUtc = localNov1.toUtc();

      final accounts = [
        Account(
          id: 'acc_1',
          name: 'Checking',
          type: AccountType.bankAccount,
          balance: Money.fromDecimalString('100.00'),
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      ];
      final categories = [
        const Category(
          id: 'cat_food',
          name: 'Food',
          type: CategoryType.expense,
          iconKey: 'restaurant',
          colorValue: 0xFF006C49,
        ),
      ];
      final txs = [
        TransactionEntity(
          id: 'tx_boundary',
          title: 'Boundary',
          type: TransactionType.expense,
          amount: Money.fromDecimalString('12.00'),
          accountId: 'acc_1',
          categoryId: 'cat_food',
          occurredAt: occurredAtUtc,
          createdAt: occurredAtUtc,
        ),
      ];

      final (y, m) = LocalCalendar.yearMonth(localNov1);
      final budgetState = BudgetState(
        year: y,
        month: m,
        budgets: [
          BudgetEntity(
            id: 'b1',
            categoryId: 'cat_food',
            year: y,
            month: m,
            limitAmount: Money.fromDecimalString('100.00'),
            updatedAt: DateTime.utc(2026, 11, 1),
          ),
        ],
      );
      final progress = budgetState.computeProgress(
        txs,
        primaryCurrencyCode: 'USD',
      );
      expect(progress.single.spentAmount.minorUnits, 1200);

      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts,
        transactions: txs,
        categories: categories,
        budgetProgressList: progress,
        referenceDate: localNov1,
        primaryCurrencyCode: 'USD',
      );
      expect(metrics.monthlyExpenses.minorUnits, 1200);
    });
  });
}
