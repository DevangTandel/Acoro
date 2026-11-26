import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  group('Phase 2: DashboardMetricsCalculator', () {
    final refDate = DateTime.utc(2026, 10, 30, 14, 0);

    final accounts = [
      Account(
        id: 'acc_checking',
        name: 'Main Checking',
        type: AccountType.bankAccount,
        balance: Money.fromDecimalString('42650.00'),
        createdAt: DateTime.utc(2026, 1, 1),
      ),
      Account(
        id: 'acc_invest',
        name: 'Vanguard Index',
        type: AccountType.investmentOrWallet,
        balance: Money.fromDecimalString('83100.00'),
        createdAt: DateTime.utc(2026, 1, 1),
      ),
      Account(
        id: 'acc_cc',
        name: 'Credit Card',
        type: AccountType.creditCard,
        balance: Money.fromDecimalString('-1250.00'),
        creditLimit: Money.fromDecimalString('5000.00'),
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    ];

    const categories = [
      Category(
        id: 'cat_food',
        name: 'Dining',
        type: CategoryType.expense,
        iconKey: 'restaurant',
        colorValue: 0xFF006C49,
      ),
      Category(
        id: 'cat_rent',
        name: 'Rent',
        type: CategoryType.expense,
        iconKey: 'home',
        colorValue: 0xFFBA1A1A,
      ),
      Category(
        id: 'cat_salary',
        name: 'Salary',
        type: CategoryType.income,
        iconKey: 'payments',
        colorValue: 0xFF006C49,
      ),
    ];

    final transactions = [
      TransactionEntity(
        id: 'tx_salary',
        title: 'Tech Corp Ltd',
        type: TransactionType.income,
        amount: Money.fromDecimalString('8400.00'),
        accountId: 'acc_checking',
        categoryId: 'cat_salary',
        occurredAt: DateTime.utc(2026, 10, 29),
        createdAt: DateTime.utc(2026, 10, 29),
      ),
      TransactionEntity(
        id: 'tx_rent',
        title: 'Monthly Rent',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('2400.00'),
        accountId: 'acc_checking',
        categoryId: 'cat_rent',
        occurredAt: DateTime.utc(2026, 10, 1),
        createdAt: DateTime.utc(2026, 10, 1),
      ),
      TransactionEntity(
        id: 'tx_dining_today',
        title: 'Starbucks Coffee',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('45.20'),
        accountId: 'acc_checking',
        categoryId: 'cat_food',
        occurredAt: DateTime.utc(2026, 10, 30, 8, 45),
        createdAt: DateTime.utc(2026, 10, 30, 8, 45),
      ),
    ];

    final budgetProgress = [
      BudgetProgress(
        budget: BudgetEntity.createId(
          year: 2026,
          month: 10,
          categoryId: 'cat_food',
          limitAmount: Money.fromDecimalString('1000.00'),
        ),
        spentAmount: Money.fromDecimalString('600.00'),
      ),
    ];

    test(
      'computes current balance, net worth, savings rate, today cashflow, largest expense, and AI insight accurately',
      () {
        final metrics = DashboardMetricsCalculator.compute(
          accounts: accounts,
          transactions: transactions,
          categories: categories,
          budgetProgressList: budgetProgress,
          referenceDate: refDate,
        );

        // Liquid balance = $42,650.00
        expect(metrics.currentBalance.minorUnits, 4265000);
        // Net worth = $42,650 + $83,100 - $1,250 = $124,500.00
        expect(metrics.netWorth.minorUnits, 12450000);
        // Monthly income = $8,400.00, Monthly expenses = $2,445.20
        expect(metrics.monthlyIncome.minorUnits, 840000);
        expect(metrics.monthlyExpenses.minorUnits, 244520);
        expect(metrics.savingsRatePercent, closeTo(70.89, 0.1));

        // Today's cashflow = -$45.20 across 1 transaction
        expect(metrics.todayNetCashflow.minorUnits, -4520);
        expect(metrics.todayTransactionCount, 1);

        // Credit card liability surfaces as an urgent PlannedBillItem
        expect(metrics.plannedBills.length, 1);
        expect(metrics.plannedBills.first.title, 'Credit Card Due');
        expect(metrics.plannedBills.first.amount.minorUnits, 125000);
        expect(metrics.plannedBills.first.isUrgent, isTrue);

        // Largest expense = Rent ($2,400.00)
        expect(metrics.largestExpenseTitle, 'Rent');
        expect(metrics.largestExpenseAmount?.minorUnits, 240000);

        // Investment value = $83,100.00 (growth stays 0 until history exists)
        expect(metrics.investmentValue.minorUnits, 8310000);
        expect(metrics.investmentGrowthPercent, 0.0);
        expect(metrics.emergencyFundRatio, 1.0);
        expect(metrics.plannedBills.first.dueLabel, 'Balance owed');
        expect(metrics.plannedBills.first.kind, PlannedBillKind.liability);

        // Insight highlights remaining budget (not period-over-period)
        expect(
          metrics.aiCoachHeadline,
          contains('40% of your Dining budget remains'),
        );
        expect(metrics.aiCoachHighlight, contains(r'$400.00 left'));
      },
    );

    test(
      'does not surface expenses as planned bills when no liability is due',
      () {
        final metrics = DashboardMetricsCalculator.compute(
          accounts: accounts
              .where((a) => a.type != AccountType.creditCard)
              .toList(),
          transactions: transactions,
          categories: categories,
          budgetProgressList: budgetProgress,
          referenceDate: refDate,
        );

        expect(metrics.largestExpenseTitle, 'Rent');
        expect(metrics.plannedBills, isEmpty);
      },
    );

    test('surfaces recurring bills due within 7 days before liabilities', () {
      final rent = TransactionEntity(
        id: 'tx_rent_tpl',
        title: 'Rent',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1200.00'),
        accountId: 'acc_checking',
        categoryId: 'cat_rent',
        isRecurring: true,
        recurrenceFrequency: RecurrenceFrequency.monthly,
        occurredAt: DateTime(2026, 10, 1, 9).toUtc(),
        createdAt: DateTime(2026, 10, 1).toUtc(),
      );
      // Due next on Nov 1 — 4 days after Oct 28.
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts,
        transactions: [rent],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: DateTime(2026, 10, 28, 12),
      );

      expect(metrics.plannedBills.length, 2);
      final first = metrics.plannedBills.first;
      expect(first.kind, PlannedBillKind.recurring);
      expect(first.title, 'Rent');
      expect(first.dueLabel, 'Due Nov 1');
      expect(first.isUrgent, isFalse);
      expect(metrics.plannedBills.last.kind, PlannedBillKind.liability);
    });

    test('recurring bill due today or tomorrow is urgent', () {
      final sub = TransactionEntity(
        id: 'tx_sub_tpl',
        title: 'Streaming',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('15.00'),
        accountId: 'acc_checking',
        isRecurring: true,
        recurrenceFrequency: RecurrenceFrequency.monthly,
        occurredAt: DateTime(2026, 10, 1, 9).toUtc(),
        createdAt: DateTime(2026, 10, 1).toUtc(),
      );
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts
            .where((a) => a.type != AccountType.creditCard)
            .toList(),
        transactions: [sub],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: DateTime(2026, 10, 31, 12),
      );

      expect(metrics.plannedBills.length, 1);
      expect(metrics.plannedBills.single.dueLabel, 'Due tomorrow');
      expect(metrics.plannedBills.single.isUrgent, isTrue);
    });

    TransactionEntity monthlyTemplate({
      String id = 'tx_rent_tpl',
      String title = 'Rent',
      String currency = 'USD',
    }) => TransactionEntity(
      id: id,
      title: title,
      type: TransactionType.expense,
      amount: Money.fromDecimalString('1200.00', currencyCode: currency),
      accountId: 'acc_checking',
      categoryId: 'cat_rent',
      isRecurring: true,
      recurrenceFrequency: RecurrenceFrequency.monthly,
      occurredAt: DateTime(2026, 10, 1, 9).toUtc(),
      createdAt: DateTime(2026, 10, 1).toUtc(),
    );

    test('rows carry ids so Home can open the template or account', () {
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts,
        transactions: [monthlyTemplate()],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: DateTime(2026, 10, 28, 12),
      );

      final recurring = metrics.plannedBills.firstWhere(
        (b) => b.kind == PlannedBillKind.recurring,
      );
      final liability = metrics.plannedBills.firstWhere(
        (b) => b.kind == PlannedBillKind.liability,
      );
      expect(recurring.transactionId, 'tx_rent_tpl');
      expect(recurring.accountId, isNull);
      expect(liability.accountId, 'acc_cc');
      expect(liability.transactionId, isNull);
    });

    test('bill that came due but is not posted yet shows as overdue', () {
      // Monthly from Oct 1 → due Nov 1; today is Nov 3 and nothing posted yet.
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts
            .where((a) => a.type != AccountType.creditCard)
            .toList(),
        transactions: [monthlyTemplate()],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: DateTime(2026, 11, 3, 12),
      );

      expect(metrics.plannedBills.length, 1);
      expect(metrics.plannedBills.single.dueLabel, 'Overdue · Nov 1');
      expect(metrics.plannedBills.single.isUrgent, isTrue);
    });

    test('bill overdue by more than a month is not surfaced', () {
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts
            .where((a) => a.type != AccountType.creditCard)
            .toList(),
        transactions: [monthlyTemplate()],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: DateTime(2026, 12, 20, 12),
      );

      // Next after Oct 1 is Nov 1 — 49 days back, outside the 31-day lookback.
      expect(metrics.plannedBills, isEmpty);
    });

    test('names the next bill when nothing is due inside the window', () {
      // Due Nov 1 is 12 days after Oct 20 — beyond the 7-day Home window.
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts
            .where((a) => a.type != AccountType.creditCard)
            .toList(),
        transactions: [monthlyTemplate()],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: DateTime(2026, 10, 20, 12),
      );

      expect(metrics.plannedBills, isEmpty);
      expect(metrics.nextRecurringBill, isNotNull);
      expect(metrics.nextRecurringBill!.title, 'Rent');
      expect(metrics.nextRecurringBill!.dueLabel, 'Due Nov 1');
      expect(metrics.nextRecurringBill!.transactionId, 'tx_rent_tpl');
    });

    test('no recurring templates means no next bill', () {
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts,
        transactions: transactions,
        categories: categories,
        budgetProgressList: const [],
        referenceDate: refDate,
      );

      expect(metrics.nextRecurringBill, isNull);
      expect(metrics.otherCurrencyBillCount, 0);
    });

    test('counts in-window bills in other currencies instead of listing', () {
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts
            .where((a) => a.type != AccountType.creditCard)
            .toList(),
        transactions: [monthlyTemplate(currency: 'EUR')],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: DateTime(2026, 10, 28, 12),
        primaryCurrencyCode: 'USD',
      );

      expect(metrics.plannedBills, isEmpty);
      expect(metrics.otherCurrencyBillCount, 1);
      expect(metrics.nextRecurringBill, isNull);
    });

    test('archived credit cards and loans are not surfaced', () {
      final archivedCard = accounts
          .firstWhere((a) => a.type == AccountType.creditCard)
          .copyWith(isArchived: true);
      final metrics = DashboardMetricsCalculator.compute(
        accounts: [
          ...accounts.where((a) => a.type != AccountType.creditCard),
          archivedCard,
        ],
        transactions: const [],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: refDate,
      );

      expect(metrics.plannedBills, isEmpty);
    });

    test('empty activity uses zeros instead of placeholder defaults', () {
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts,
        transactions: const [],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: refDate,
      );

      expect(metrics.financialHealthScore, 0);
      expect(metrics.savingsRatePercent, 0);
      expect(metrics.investmentGrowthPercent, 0.0);
      expect(metrics.emergencyFundTarget.minorUnits, 0);
      expect(metrics.emergencyFundSaved.minorUnits, 0);
      expect(metrics.emergencyFundRatio, 0.0);
      expect(metrics.spendingTrendBars, everyElement(0.0));
      expect(metrics.aiCoachHighlight, contains('Insights appear'));
      expect(metrics.aiCoachHighlight, isNot(contains('AI Coach will')));
    });
  });
}
