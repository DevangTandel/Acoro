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

    test(
      'ignores transfers and other currencies and keeps month and today boundaries',
      () {
        final metrics = DashboardMetricsCalculator.compute(
          accounts: [
            _account(
              id: 'acc_checking',
              name: 'Checking',
              type: AccountType.bankAccount,
              balance: '100.00',
            ),
          ],
          transactions: [
            _tx(
              id: 'today_dining',
              title: 'Lunch',
              type: TransactionType.expense,
              amount: '10.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'today_pay',
              title: 'Pay',
              type: TransactionType.income,
              amount: '4.00',
              categoryId: 'cat_salary',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'today_move',
              title: 'Move',
              type: TransactionType.transfer,
              amount: '500.00',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'today_eur',
              title: 'Euro meal',
              type: TransactionType.expense,
              amount: '80.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 10, 30),
              currencyCode: 'EUR',
            ),
            _tx(
              id: 'yesterday',
              title: 'Yesterday',
              type: TransactionType.expense,
              amount: '3.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 10, 29),
            ),
            _tx(
              id: 'month_start',
              title: 'October 1',
              type: TransactionType.expense,
              amount: '7.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 10, 1),
            ),
            _tx(
              id: 'prior_month',
              title: 'September',
              type: TransactionType.expense,
              amount: '100.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 9, 30),
            ),
            _tx(
              id: 'cash_gift',
              title: 'Cash gift',
              type: TransactionType.expense,
              amount: '40.00',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'zero',
              title: 'Zero snack',
              type: TransactionType.expense,
              amount: '0.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 10, 30),
            ),
          ],
          categories: categories,
          budgetProgressList: const [],
          referenceDate: _noon(2026, 10, 30),
          primaryCurrencyCode: 'USD',
        );

        expect(metrics.monthlyExpenses.minorUnits, 6000);
        expect(metrics.monthlyIncome.minorUnits, 400);
        expect(metrics.monthlyNetCashflow.minorUnits, -5600);
        expect(metrics.hasMonthlyActivity, isTrue);
        expect(metrics.savingsRatePercent, -100);
        expect(metrics.todayTransactionCount, 5);
        expect(metrics.todayNetCashflow.minorUnits, -4600);
        expect(metrics.largestExpenseTitle, 'Cash gift');
        expect(metrics.largestExpenseAmount?.minorUnits, 4000);
      },
    );

    test('savings rate stays zero when income is missing or fully spent', () {
      DashboardSummaryMetrics compute(List<TransactionEntity> txs) {
        return DashboardMetricsCalculator.compute(
          accounts: const [],
          transactions: txs,
          categories: categories,
          budgetProgressList: const [],
          referenceDate: _noon(2026, 10, 30),
          primaryCurrencyCode: 'USD',
        );
      }

      final noIncome = compute([
        _tx(
          id: 'rent',
          title: 'Rent',
          type: TransactionType.expense,
          amount: '50.00',
          categoryId: 'cat_rent',
          occurredAt: _noon(2026, 10, 2),
        ),
      ]);
      expect(noIncome.savingsRatePercent, 0);
      expect(noIncome.monthlyNetCashflow.minorUnits, -5000);
      expect(noIncome.hasMonthlyActivity, isTrue);

      final even = compute([
        _tx(
          id: 'pay',
          title: 'Pay',
          type: TransactionType.income,
          amount: '50.00',
          categoryId: 'cat_salary',
          occurredAt: _noon(2026, 10, 2),
        ),
        _tx(
          id: 'rent',
          title: 'Rent',
          type: TransactionType.expense,
          amount: '50.00',
          categoryId: 'cat_rent',
          occurredAt: _noon(2026, 10, 3),
        ),
      ]);
      expect(even.savingsRatePercent, 0);
      expect(even.monthlyNetCashflow.isZero, isTrue);
      expect(even.hasMonthlyActivity, isTrue);
    });

    test(
      'emergency target floors, caps, and ignores a negative liquid balance',
      () {
        DashboardSummaryMetrics compute({
          required String balance,
          required String expense,
        }) {
          return DashboardMetricsCalculator.compute(
            accounts: [
              _account(
                id: 'acc_checking',
                name: 'Checking',
                type: AccountType.bankAccount,
                balance: balance,
              ),
            ],
            transactions: [
              _tx(
                id: 'spend',
                title: 'Spend',
                type: TransactionType.expense,
                amount: expense,
                categoryId: 'cat_food',
                occurredAt: _noon(2026, 10, 15),
              ),
            ],
            categories: categories,
            budgetProgressList: const [],
            referenceDate: _noon(2026, 10, 30),
            primaryCurrencyCode: 'USD',
          );
        }

        final small = compute(balance: '100.00', expense: '10.00');
        expect(small.emergencyFundTarget.minorUnits, 500000);
        expect(small.emergencyFundSaved.minorUnits, 10000);
        expect(small.emergencyFundRatio, closeTo(0.02, 0.000001));

        final large = compute(balance: '80000.00', expense: '20000.00');
        expect(large.emergencyFundTarget.minorUnits, 5000000);
        expect(large.emergencyFundSaved.minorUnits, 5000000);
        expect(large.emergencyFundRatio, 1);

        final overdrawn = compute(balance: '-100.00', expense: '10.00');
        expect(overdrawn.emergencyFundTarget.minorUnits, 500000);
        expect(overdrawn.emergencyFundSaved.minorUnits, 0);
        expect(overdrawn.emergencyFundRatio, 0);
      },
    );

    test(
      'six-bar trend uses the last 30 days and ignores transfers and income',
      () {
        final metrics = DashboardMetricsCalculator.compute(
          accounts: [
            _account(
              id: 'acc_checking',
              name: 'Checking',
              type: AccountType.bankAccount,
              balance: '10.00',
            ),
          ],
          transactions: [
            _tx(
              id: 'today',
              title: 'Today',
              type: TransactionType.expense,
              amount: '50.00',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'five_days',
              title: 'Five days ago',
              type: TransactionType.expense,
              amount: '10.00',
              occurredAt: _noon(2026, 10, 25),
            ),
            _tx(
              id: 'move',
              title: 'Move',
              type: TransactionType.transfer,
              amount: '1000.00',
              occurredAt: _noon(2026, 10, 25),
            ),
            _tx(
              id: 'twenty_nine',
              title: 'Twenty nine days ago',
              type: TransactionType.expense,
              amount: '20.00',
              occurredAt: _noon(2026, 10, 1),
            ),
            _tx(
              id: 'income',
              title: 'Pay',
              type: TransactionType.income,
              amount: '1000.00',
              occurredAt: _noon(2026, 10, 1),
            ),
            _tx(
              id: 'thirty',
              title: 'Thirty days ago',
              type: TransactionType.expense,
              amount: '99.00',
              occurredAt: _noon(2026, 9, 30),
            ),
          ],
          categories: categories,
          budgetProgressList: const [],
          referenceDate: _noon(2026, 10, 30),
          primaryCurrencyCode: 'USD',
        );

        expect(metrics.spendingTrendBars[0], closeTo(0.4, 0.000001));
        expect(metrics.spendingTrendBars[1], 0);
        expect(metrics.spendingTrendBars[2], 0);
        expect(metrics.spendingTrendBars[3], 0);
        expect(metrics.spendingTrendBars[4], closeTo(0.2, 0.000001));
        expect(metrics.spendingTrendBars[5], closeTo(1, 0.000001));
      },
    );

    test(
      'available years include the reference year and stay newest first',
      () {
        final years = DashboardMetricsCalculator.availableTransactionYears(
          transactions: [
            _tx(
              id: 'old_income',
              title: 'Old pay',
              type: TransactionType.income,
              amount: '10.00',
              occurredAt: _noon(2019, 3, 2),
            ),
            _tx(
              id: 'later',
              title: 'Later',
              type: TransactionType.expense,
              amount: '10.00',
              occurredAt: _noon(2026, 1, 15),
            ),
          ],
          referenceDate: _noon(2020, 6, 1),
        );

        expect(years, [2026, 2020, 2019]);
        expect(
          DashboardMetricsCalculator.availableTransactionYears(
            transactions: const [],
            referenceDate: _noon(2020, 1, 15),
          ),
          [2020],
        );
      },
    );

    test('liquid, net worth, and bills follow account type and currency', () {
      final metrics = DashboardMetricsCalculator.compute(
        accounts: [
          _account(
            id: 'cash',
            name: 'Wallet cash',
            type: AccountType.cash,
            balance: '1.00',
          ),
          _account(
            id: 'checking',
            name: 'Checking',
            type: AccountType.bankAccount,
            balance: '100.00',
            includeInNetWorth: false,
          ),
          _account(
            id: 'savings',
            name: 'Savings',
            type: AccountType.savings,
            balance: '50.00',
          ),
          _account(
            id: 'wallet',
            name: 'Wallet',
            type: AccountType.wallet,
            balance: '25.00',
          ),
          _account(
            id: 'inv_down',
            name: 'Down fund',
            type: AccountType.investment,
            balance: '-10.00',
          ),
          _account(
            id: 'inv_up',
            name: 'Up fund',
            type: AccountType.investment,
            balance: '30.00',
          ),
          _account(
            id: 'zero_card',
            name: 'Zero card',
            type: AccountType.creditCard,
            balance: '0.00',
          ),
          _account(
            id: 'paid',
            name: 'Paid',
            type: AccountType.creditCard,
            balance: '5.00',
          ),
          _account(
            id: 'visa',
            name: 'Visa',
            type: AccountType.creditCard,
            balance: '-40.00',
          ),
          _account(
            id: 'car',
            name: 'Car',
            type: AccountType.loan,
            balance: '-80.00',
          ),
          _account(
            id: 'zoo',
            name: 'Zoo',
            type: AccountType.loan,
            balance: '-10.00',
          ),
          _account(
            id: 'old_card',
            name: 'Old Card',
            type: AccountType.creditCard,
            balance: '-200.00',
            includeInNetWorth: false,
            isArchived: true,
          ),
          _account(
            id: 'eur',
            name: 'Euro',
            type: AccountType.bankAccount,
            balance: '1000.00',
            currencyCode: 'EUR',
          ),
        ],
        transactions: const [],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: _noon(2026, 10, 30),
        primaryCurrencyCode: 'USD',
      );

      expect(metrics.activeAccountCount, 11);
      expect(metrics.currentBalance.minorUnits, 17600);
      expect(metrics.netWorth.minorUnits, -2900);
      expect(metrics.investmentValue.minorUnits, 3000);
      expect(metrics.plannedBills.map((bill) => bill.title).toList(), [
        'Visa Due',
        'Car',
        'Zoo',
      ]);
      expect(metrics.plannedBills.first.isUrgent, isTrue);
      expect(metrics.plannedBills[1].isUrgent, isFalse);
      expect(metrics.plannedBills[1].kind, PlannedBillKind.liability);
      expect(
        metrics.plannedBills.every((bill) => bill.dueLabel == 'Balance owed'),
        isTrue,
      );
    });

    test(
      'AI coach uses the first safe or exceeded budget and skips warnings',
      () {
        const coachCategories = [
          Category(
            id: 'cat_food',
            name: 'Dining',
            type: CategoryType.expense,
            iconKey: 'restaurant',
            colorValue: 0xFF006C49,
          ),
          Category(
            id: 'cat_shop',
            name: 'Grocery',
            type: CategoryType.expense,
            iconKey: 'shopping_bag',
            colorValue: 0xFFBA1A1A,
          ),
        ];

        DashboardSummaryMetrics compute({
          required List<BudgetProgress> budgets,
          required List<TransactionEntity> transactions,
        }) {
          return DashboardMetricsCalculator.compute(
            accounts: const [],
            transactions: transactions,
            categories: coachCategories,
            budgetProgressList: budgets,
            referenceDate: _noon(2026, 10, 30),
            primaryCurrencyCode: 'USD',
          );
        }

        final exceeded = compute(
          budgets: [
            _budget(categoryId: 'cat_food', spent: '120.00', limit: '100.00'),
          ],
          transactions: const [],
        );
        expect(exceeded.aiCoachHeadline, 'Dining is over budget by \$20.00.');
        expect(exceeded.aiCoachHighlight, 'Spent \$120.00 of \$100.00.');

        final firstSafe = compute(
          budgets: [
            _budget(categoryId: 'cat_food', spent: '10.00', limit: '100.00'),
            _budget(categoryId: 'cat_shop', spent: '150.00', limit: '100.00'),
          ],
          transactions: const [],
        );
        expect(firstSafe.aiCoachHeadline, '90% of your Dining budget remains.');
        expect(firstSafe.aiCoachHighlight, contains(r'$90.00 left'));

        final warningThenSavings = compute(
          budgets: [
            _budget(categoryId: 'cat_food', spent: '85.00', limit: '100.00'),
          ],
          transactions: [
            _tx(
              id: 'pay',
              title: 'Pay',
              type: TransactionType.income,
              amount: '200.00',
              occurredAt: _noon(2026, 10, 2),
            ),
            _tx(
              id: 'rent',
              title: 'Rent',
              type: TransactionType.expense,
              amount: '50.00',
              occurredAt: _noon(2026, 10, 3),
            ),
          ],
        );
        expect(
          warningThenSavings.aiCoachHeadline,
          'Your savings rate is 75.0%.',
        );
        expect(
          warningThenSavings.aiCoachHighlight,
          'On track to save \$150.00 this month.',
        );

        final generic = compute(
          budgets: const [],
          transactions: [
            _tx(
              id: 'pay',
              title: 'Pay',
              type: TransactionType.income,
              amount: '10.00',
              occurredAt: _noon(2026, 10, 2),
            ),
            _tx(
              id: 'rent',
              title: 'Rent',
              type: TransactionType.expense,
              amount: '40.00',
              occurredAt: _noon(2026, 10, 3),
            ),
          ],
        );
        expect(
          generic.aiCoachHeadline,
          'Track your daily expenses and category budgets.',
        );
      },
    );

    test('a recurring bill due on the reference day says due today', () {
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts
            .where((account) => account.type != AccountType.creditCard)
            .toList(),
        transactions: [monthlyTemplate()],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: _noon(2026, 11, 1),
      );

      expect(metrics.plannedBills.single.dueLabel, 'Due today');
      expect(metrics.plannedBills.single.isUrgent, isTrue);
    });

    test('a bill due in 7 days stays in the window and day 8 does not', () {
      DashboardSummaryMetrics compute(DateTime reference) {
        return DashboardMetricsCalculator.compute(
          accounts: accounts
              .where((account) => account.type != AccountType.creditCard)
              .toList(),
          transactions: [monthlyTemplate()],
          categories: categories,
          budgetProgressList: const [],
          referenceDate: reference,
        );
      }

      final onTheEdge = compute(_noon(2026, 10, 25));
      expect(onTheEdge.plannedBills.single.dueLabel, 'Due Nov 1');
      expect(onTheEdge.nextRecurringBill, isNull);

      final outside = compute(_noon(2026, 10, 24));
      expect(outside.plannedBills, isEmpty);
      expect(outside.nextRecurringBill?.dueLabel, 'Due Nov 1');
    });

    test('an other-currency bill outside the window is not counted', () {
      final metrics = DashboardMetricsCalculator.compute(
        accounts: accounts
            .where((account) => account.type != AccountType.creditCard)
            .toList(),
        transactions: [monthlyTemplate(currency: 'EUR')],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: _noon(2026, 10, 20),
        primaryCurrencyCode: 'USD',
      );

      expect(metrics.plannedBills, isEmpty);
      expect(metrics.otherCurrencyBillCount, 0);
      expect(metrics.nextRecurringBill, isNull);
    });
  });
}

DateTime _noon(int year, int month, int day) =>
    DateTime.utc(year, month, day, 12);

Account _account({
  required String id,
  required String name,
  required AccountType type,
  required String balance,
  String currencyCode = 'USD',
  bool includeInNetWorth = true,
  bool isArchived = false,
}) {
  return Account(
    id: id,
    name: name,
    type: type,
    balance: Money.fromDecimalString(balance, currencyCode: currencyCode),
    includeInNetWorth: includeInNetWorth,
    isArchived: isArchived,
    createdAt: _noon(2026, 1, 1),
  );
}

TransactionEntity _tx({
  required String id,
  required String title,
  required TransactionType type,
  required String amount,
  required DateTime occurredAt,
  String? categoryId,
  String currencyCode = 'USD',
}) {
  return TransactionEntity(
    id: id,
    title: title,
    type: type,
    amount: Money.fromDecimalString(amount, currencyCode: currencyCode),
    accountId: 'acc_checking',
    categoryId: categoryId,
    occurredAt: occurredAt,
    createdAt: occurredAt,
  );
}

BudgetProgress _budget({
  required String categoryId,
  required String spent,
  required String limit,
}) {
  return BudgetProgress(
    budget: BudgetEntity.createId(
      year: 2026,
      month: 10,
      categoryId: categoryId,
      limitAmount: Money.fromDecimalString(limit),
      updatedAt: _noon(2026, 10, 1),
    ),
    spentAmount: Money.fromDecimalString(spent),
  );
}
