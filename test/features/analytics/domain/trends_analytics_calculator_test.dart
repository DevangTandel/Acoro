import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  group('Phase 1: TrendsAnalyticsCalculator & PlainTopBar Trend Button', () {
    final refDate = DateTime.utc(2026, 10, 30); // Friday

    const categories = [
      Category(
        id: 'cat_housing',
        name: 'Housing',
        type: CategoryType.expense,
        iconKey: 'home',
        colorValue: 0xFF0B1C30,
      ),
      Category(
        id: 'cat_grocery',
        name: 'Grocery',
        type: CategoryType.expense,
        iconKey: 'restaurant',
        colorValue: 0xFF006C49,
      ),
      Category(
        id: 'cat_travel',
        name: 'Travel',
        type: CategoryType.expense,
        iconKey: 'directions_car',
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
        title: 'Salary Deposit',
        type: TransactionType.income,
        amount: Money.fromDecimalString('8400.00'),
        accountId: 'acc_1',
        categoryId: 'cat_salary',
        occurredAt: DateTime.utc(2026, 10, 26), // Monday of current week
        createdAt: DateTime.utc(2026, 10, 26),
      ),
      TransactionEntity(
        id: 'tx_housing',
        title: 'Apartment Lease',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1890.00'),
        accountId: 'acc_1',
        categoryId: 'cat_housing',
        occurredAt: DateTime.utc(2026, 10, 27), // Tuesday
        createdAt: DateTime.utc(2026, 10, 27),
      ),
      TransactionEntity(
        id: 'tx_grocery',
        title: 'Grocery Market',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1260.00'),
        accountId: 'acc_1',
        categoryId: 'cat_grocery',
        occurredAt: DateTime.utc(2026, 10, 28), // Wednesday
        createdAt: DateTime.utc(2026, 10, 28),
      ),
      TransactionEntity(
        id: 'tx_travel',
        title: 'Flight Tickets',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1050.00'),
        accountId: 'acc_1',
        categoryId: 'cat_travel',
        occurredAt: DateTime.utc(2026, 10, 29), // Thursday
        createdAt: DateTime.utc(2026, 10, 29),
      ),
    ];

    final budgets = [
      BudgetProgress(
        budget: BudgetEntity.createId(
          year: 2026,
          month: 10,
          categoryId: 'cat_housing',
          limitAmount: Money.fromDecimalString('5120.00'),
        ),
        spentAmount: Money.fromDecimalString('4200.00'), // ~82%
      ),
    ];

    test(
      r'computes Weekly Mon..Sun series, Top 3 Categories ($4.2k), Budget Utilization (82%), and Trend Indicators',
      () {
        final summary = TrendsAnalyticsCalculator.compute(
          period: TrendTimePeriod.weekly,
          transactions: transactions,
          categories: categories,
          budgetProgressList: budgets,
          referenceDate: refDate,
        );

        // 7 weekday buckets (Mon..Sun)
        expect(summary.cashFlowSeries.length, 7);
        expect(summary.cashFlowSeries.first.label, 'Mon');
        expect(summary.cashFlowSeries.first.income.minorUnits, 840000);
        expect(summary.cashFlowSeries[1].label, 'Tue');
        expect(summary.cashFlowSeries[1].expense.minorUnits, 189000);

        // Top 3 categories sum = $1,890 + $1,260 + $1,050 = $4,200 ($4.2k)
        expect(summary.topCategoriesCompactLabel, r'$4.2k');
        expect(summary.topCategories.length, 3);
        expect(summary.topCategories[0].categoryName, 'Housing');
        expect(summary.topCategories[0].sharePercent, 45);
        expect(summary.topCategories[1].categoryName, 'Grocery');
        expect(summary.topCategories[1].sharePercent, 30);
        expect(summary.topCategories[2].categoryName, 'Travel');
        expect(summary.topCategories[2].sharePercent, 25);

        // Budget utilization = 4200 / 5120 = 82%
        expect(summary.budgetUtilizationPercent, 82);

        // Trend indicators
        expect(summary.trendIndicators.length, 4);
        expect(summary.trendIndicators.first.statusLabel, 'Income');

        // No prior month → honest variance copy (not hardcoded 15%)
        expect(summary.aiCoachVariancePercentText, 'new this week');
        expect(
          summary.aiCoachRecommendationText,
          '— no prior week to compare yet.',
        );
        expect(summary.periodSpend.minorUnits, 420000);
        expect(summary.spendWindowLabel, 'this week');
        expect(summary.monthOverMonthDeltaPercent, 0.0);

        // Net savings this month = 8400 - 4200 = 4200 → annualize ×12
        expect(summary.projectedAnnualExtraSavings.minorUnits, 4200 * 100 * 12);
        expect(summary.nextMonthTargetSavings.minorUnits, 4200 * 100);
        // Confidence score is unused in UI — always 0 (honesty pass).
        expect(summary.confidenceScorePercent, 0);
      },
    );

    test(
      'weekly omits an expense from earlier in the month; monthly and yearly keep it',
      () {
        final earlier = TransactionEntity(
          id: 'tx_early',
          title: 'Earlier lease',
          type: TransactionType.expense,
          amount: Money.fromDecimalString('500.00'),
          accountId: 'acc_1',
          categoryId: 'cat_housing',
          occurredAt: DateTime.utc(2026, 10, 1, 12),
          createdAt: DateTime.utc(2026, 10, 1, 12),
        );
        final withEarlier = [...transactions, earlier];

        TrendsAnalyticsSummary compute(TrendTimePeriod period) {
          return TrendsAnalyticsCalculator.compute(
            period: period,
            transactions: withEarlier,
            categories: categories,
            budgetProgressList: budgets,
            referenceDate: refDate,
            budgetYear: period == TrendTimePeriod.yearly ? 2020 : 2026,
            budgetMonth: period == TrendTimePeriod.yearly ? 1 : 10,
          );
        }

        final weekly = compute(TrendTimePeriod.weekly);
        final monthly = compute(TrendTimePeriod.monthly);
        final yearly = compute(TrendTimePeriod.yearly);

        expect(weekly.periodSpend.minorUnits, 420000);
        expect(weekly.topCategories.first.amount.minorUnits, 189000);
        expect(weekly.periodRangeLabel, '26 Oct – 1 Nov 2026');
        expect(weekly.thisMonthTotalSpend.minorUnits, 470000);
        expect(weekly.budgetUtilizationPercent, 82);
        expect(weekly.budgetMonthLabel, 'October budget');

        expect(monthly.periodSpend.minorUnits, 470000);
        expect(monthly.topCategories.first.amount.minorUnits, 239000);
        expect(monthly.spendWindowLabel, 'this month');
        expect(monthly.periodRangeLabel, 'October 2026');
        expect(monthly.comparisonTitle, 'This Month vs Last');
        expect(monthly.budgetUtilizationPercent, 82);

        expect(yearly.periodSpend.minorUnits, 470000);
        expect(yearly.spendWindowLabel, 'this year');
        expect(yearly.periodRangeLabel, '2026');
        expect(yearly.budgetMonthLabel, 'January 2020 budget');
        expect(yearly.budgetUtilizationPercent, 82);
        expect(yearly.projectedAnnualExtraSavings.minorUnits, 3700 * 100 * 12);
      },
    );

    test(
      'empty activity uses zeros — no fake MoM, projected, or confidence',
      () {
        final summary = TrendsAnalyticsCalculator.compute(
          period: TrendTimePeriod.monthly,
          transactions: const [],
          categories: categories,
          budgetProgressList: const [],
          referenceDate: refDate,
        );

        expect(summary.monthOverMonthDeltaPercent, 0.0);
        expect(summary.monthComparisonProgress, 0.0);
        expect(summary.projectedAnnualExtraSavings.isZero, isTrue);
        expect(summary.nextMonthTargetSavings.isZero, isTrue);
        expect(summary.confidenceScorePercent, 0);
        expect(summary.aiCoachVariancePercentText, 'unchanged');
        expect(summary.topCategories, isEmpty);
      },
    );

    test(
      'weekly, monthly, and yearly chips filter different windows and keep the calendar month',
      () {
        const ledgerCategories = [
          Category(
            id: 'cat_housing',
            name: 'Housing',
            type: CategoryType.expense,
            iconKey: 'home',
            colorValue: 0xFF0B1C30,
          ),
          Category(
            id: 'cat_grocery',
            name: 'Grocery',
            type: CategoryType.expense,
            iconKey: 'restaurant',
            colorValue: 0xFF006C49,
          ),
          Category(
            id: 'cat_fun',
            name: 'Fun',
            type: CategoryType.expense,
            iconKey: 'movie',
            colorValue: 0xFF7C4DFF,
          ),
          Category(
            id: 'cat_coffee',
            name: 'Coffee',
            type: CategoryType.expense,
            iconKey: 'cafe',
            colorValue: 0xFFBA1A1A,
          ),
          Category(
            id: 'cat_dining',
            name: 'Dining',
            type: CategoryType.expense,
            iconKey: 'restaurant',
            colorValue: 0xFF006C49,
          ),
          Category(
            id: 'cat_salary',
            name: 'Salary',
            type: CategoryType.income,
            iconKey: 'payments',
            colorValue: 0xFF006C49,
          ),
        ];

        final ledger = [
          _tx(
            id: 'mon_housing',
            title: 'Lease',
            type: TransactionType.expense,
            amount: '40.00',
            categoryId: 'cat_housing',
            occurredAt: _noon(2026, 10, 26),
          ),
          _tx(
            id: 'mon_missing',
            title: 'Misc',
            type: TransactionType.expense,
            amount: '15.00',
            categoryId: 'missing',
            occurredAt: _noon(2026, 10, 26),
          ),
          _tx(
            id: 'mon_cash',
            title: 'Cash',
            type: TransactionType.expense,
            amount: '7.00',
            occurredAt: _noon(2026, 10, 26),
          ),
          _tx(
            id: 'mon_pay',
            title: 'Pay',
            type: TransactionType.income,
            amount: '200.00',
            categoryId: 'cat_salary',
            occurredAt: _noon(2026, 10, 26),
          ),
          _tx(
            id: 'mon_transfer',
            title: 'Move',
            type: TransactionType.transfer,
            amount: '999.00',
            occurredAt: _noon(2026, 10, 26),
          ),
          _tx(
            id: 'mon_eur',
            title: 'Euro meal',
            type: TransactionType.expense,
            amount: '999.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2026, 10, 26),
            currencyCode: 'EUR',
          ),
          _tx(
            id: 'wed_fun',
            title: 'Show',
            type: TransactionType.expense,
            amount: '5.00',
            categoryId: 'cat_fun',
            occurredAt: _noon(2026, 10, 28),
          ),
          _tx(
            id: 'thu_coffee',
            title: 'Coffee',
            type: TransactionType.expense,
            amount: '1.00',
            categoryId: 'cat_coffee',
            occurredAt: _noon(2026, 10, 29),
          ),
          _tx(
            id: 'sun_grocery',
            title: 'Market',
            type: TransactionType.expense,
            amount: '10.00',
            categoryId: 'cat_grocery',
            occurredAt: _noon(2026, 11, 1),
          ),
          _tx(
            id: 'next_mon',
            title: 'Flight',
            type: TransactionType.expense,
            amount: '80.00',
            categoryId: 'cat_travel',
            occurredAt: _noon(2026, 11, 2),
          ),
          _tx(
            id: 'prev_week',
            title: 'Dinner',
            type: TransactionType.expense,
            amount: '20.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2026, 10, 25),
          ),
          _tx(
            id: 'oct_1',
            title: 'Earlier lease',
            type: TransactionType.expense,
            amount: '100.00',
            categoryId: 'cat_housing',
            occurredAt: _noon(2026, 10, 1),
          ),
          _tx(
            id: 'sep',
            title: 'September dinner',
            type: TransactionType.expense,
            amount: '80.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2026, 9, 15),
          ),
          _tx(
            id: 'aug',
            title: 'August dinner',
            type: TransactionType.expense,
            amount: '200.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2026, 8, 31),
          ),
          _tx(
            id: 'may',
            title: 'May dinner',
            type: TransactionType.expense,
            amount: '11.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2026, 5, 15),
          ),
          _tx(
            id: 'apr',
            title: 'April dinner',
            type: TransactionType.expense,
            amount: '13.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2026, 4, 15),
          ),
          _tx(
            id: 'y2025',
            title: 'Last year',
            type: TransactionType.expense,
            amount: '50.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2025, 6, 1),
          ),
          _tx(
            id: 'y2024',
            title: 'Two years ago',
            type: TransactionType.expense,
            amount: '3.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2024, 6, 1),
          ),
          _tx(
            id: 'y2021',
            title: 'Outside the five-year chart',
            type: TransactionType.expense,
            amount: '9.00',
            categoryId: 'cat_dining',
            occurredAt: _noon(2021, 6, 1),
          ),
        ];

        TrendsAnalyticsSummary compute(TrendTimePeriod period) {
          return TrendsAnalyticsCalculator.compute(
            period: period,
            transactions: ledger,
            categories: ledgerCategories,
            budgetProgressList: const [],
            referenceDate: _noon(2026, 10, 30),
            primaryCurrencyCode: 'USD',
          );
        }

        final weekly = compute(TrendTimePeriod.weekly);
        final monthly = compute(TrendTimePeriod.monthly);
        final yearly = compute(TrendTimePeriod.yearly);

        expect(weekly.periodSpend.minorUnits, 7800);
        expect(weekly.periodDeltaPercent, 290);
        expect(weekly.monthOverMonthDeltaPercent, 135);
        expect(weekly.aiCoachVarianceCategory, 'overall');
        expect(weekly.aiCoachVariancePercentText, '290% higher');
        expect(weekly.aiCoachRecommendationText, 'than last week.');
        expect(weekly.periodComparisonProgress, closeTo(0.39, 0.000001));
        expect(weekly.cashFlowSeries.map((point) => point.label).toList(), [
          'Mon',
          'Tue',
          'Wed',
          'Thu',
          'Fri',
          'Sat',
          'Sun',
        ]);
        expect(weekly.cashFlowSeries.first.expense.minorUnits, 6200);
        expect(weekly.cashFlowSeries.first.income.minorUnits, 20000);
        expect(weekly.cashFlowSeries[2].expense.minorUnits, 500);
        expect(weekly.cashFlowSeries[3].expense.minorUnits, 100);
        expect(weekly.cashFlowSeries[6].expense.minorUnits, 1000);
        expect(
          _expenseMinor(weekly.cashFlowSeries),
          weekly.periodSpend.minorUnits,
        );
        expect(
          weekly.topCategories.map((share) => share.categoryName).toList(),
          ['Housing', 'General', 'Grocery'],
        );
        expect(
          weekly.topCategories.map((share) => share.sharePercent).toList(),
          [62, 23, 15],
        );
        expect(weekly.topCategories[1].categoryId, 'missing');
        expect(weekly.topCategories[1].colorValue, 0xFF0B1C30);
        expect(weekly.topCategories.first.amount.minorUnits, 4000);

        expect(monthly.periodSpend.minorUnits, 18800);
        expect(monthly.periodDeltaPercent, 135);
        expect(monthly.aiCoachVariancePercentText, '135% higher');
        expect(monthly.aiCoachRecommendationText, 'than last month.');
        expect(monthly.comparedWithLabel, 'COMPARED TO LAST MONTH');
        expect(monthly.periodComparisonProgress, closeTo(0.94, 0.000001));
        expect(monthly.cashFlowSeries.map((point) => point.label).toList(), [
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
        ]);
        expect(monthly.cashFlowSeries[0].expense.minorUnits, 1100);
        expect(monthly.cashFlowSeries[3].expense.minorUnits, 20000);
        expect(monthly.cashFlowSeries[4].expense.minorUnits, 8000);
        expect(monthly.cashFlowSeries.last.expense.minorUnits, 18800);
        expect(_expenseMinor(monthly.cashFlowSeries), 47900);
        expect(
          monthly.topCategories.map((share) => share.categoryName).toList(),
          ['Housing', 'Dining', 'General'],
        );
        expect(
          monthly.topCategories
              .map((share) => share.amount.minorUnits)
              .toList(),
          [14000, 2000, 1500],
        );
        expect(
          monthly.topCategories.map((share) => share.sharePercent).toList(),
          [80, 11, 9],
        );

        expect(yearly.periodSpend.minorUnits, 58200);
        expect(yearly.periodDeltaPercent, 1064);
        expect(yearly.aiCoachVariancePercentText, '1064% higher');
        expect(yearly.aiCoachRecommendationText, 'than last year.');
        expect(yearly.comparedWithLabel, 'COMPARED TO LAST YEAR');
        expect(yearly.periodComparisonProgress, 1);
        expect(yearly.cashFlowSeries.map((point) => point.label).toList(), [
          '2022',
          '2023',
          '2024',
          '2025',
          '2026',
        ]);
        expect(yearly.cashFlowSeries[2].expense.minorUnits, 300);
        expect(yearly.cashFlowSeries[3].expense.minorUnits, 5000);
        expect(
          yearly.cashFlowSeries.last.expense.minorUnits,
          yearly.periodSpend.minorUnits,
        );
        expect(yearly.topCategories.first.categoryName, 'Dining');
        expect(yearly.topCategories.first.amount.minorUnits, 32400);

        for (final summary in [weekly, monthly, yearly]) {
          expect(summary.thisMonthTotalSpend.minorUnits, 18800);
          expect(summary.monthOverMonthDeltaPercent, 135);
          expect(summary.projectedAnnualExtraSavings.minorUnits, 14400);
          expect(summary.nextMonthTargetSavings.minorUnits, 1200);
          expect(summary.budgetUtilizationPercent, 0);
          expect(summary.trendIndicators, hasLength(5));
        }
      },
    );

    test('a quiet week after last week is 100% lower, not unchanged', () {
      final summary = TrendsAnalyticsCalculator.compute(
        period: TrendTimePeriod.weekly,
        transactions: [
          _tx(
            id: 'prev',
            title: 'Last Sunday',
            type: TransactionType.expense,
            amount: '20.00',
            categoryId: 'cat_housing',
            occurredAt: _noon(2026, 10, 25),
          ),
        ],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: _noon(2026, 10, 30),
      );

      expect(summary.periodSpend.isZero, isTrue);
      expect(summary.periodDeltaPercent, -100);
      expect(summary.aiCoachVariancePercentText, '100% lower');
      expect(summary.aiCoachRecommendationText, 'than last week.');
      expect(summary.thisMonthTotalSpend.minorUnits, 2000);
    });

    test('week range labels stay in one month or cross the new year', () {
      final sameMonth = TrendsAnalyticsCalculator.compute(
        period: TrendTimePeriod.weekly,
        transactions: const [],
        categories: categories,
        budgetProgressList: const [],
        referenceDate: _noon(2026, 12, 9),
      );
      expect(sameMonth.periodRangeLabel, '7\u201313 Dec 2026');

      final newYearLedger = [
        _tx(
          id: 'prior_year_monday',
          title: 'New Year Eve week',
          type: TransactionType.expense,
          amount: '8.00',
          categoryId: 'cat_housing',
          occurredAt: _noon(2025, 12, 29),
        ),
        _tx(
          id: 'prior_year_sunday',
          title: 'Previous Sunday',
          type: TransactionType.expense,
          amount: '4.00',
          categoryId: 'cat_grocery',
          occurredAt: _noon(2025, 12, 28),
        ),
        _tx(
          id: 'sunday',
          title: 'Sunday shop',
          type: TransactionType.expense,
          amount: '6.00',
          categoryId: 'cat_grocery',
          occurredAt: _noon(2026, 1, 4),
        ),
        _tx(
          id: 'sunday_pay',
          title: 'Pay',
          type: TransactionType.income,
          amount: '20.00',
          categoryId: 'cat_salary',
          occurredAt: _noon(2026, 1, 4),
        ),
      ];

      final crossing = TrendsAnalyticsCalculator.compute(
        period: TrendTimePeriod.weekly,
        transactions: newYearLedger,
        categories: categories,
        budgetProgressList: const [],
        referenceDate: _noon(2026, 1, 1),
        primaryCurrencyCode: 'USD',
      );

      expect(crossing.periodRangeLabel, '29 Dec 2025 \u2013 4 Jan 2026');
      expect(crossing.periodSpend.minorUnits, 1400);
      expect(crossing.cashFlowSeries.first.expense.minorUnits, 800);
      expect(crossing.cashFlowSeries.last.expense.minorUnits, 600);
      expect(crossing.cashFlowSeries.last.income.minorUnits, 2000);
      expect(
        _expenseMinor(crossing.cashFlowSeries),
        crossing.periodSpend.minorUnits,
      );
      expect(crossing.periodDeltaPercent, 250);
      expect(crossing.aiCoachVariancePercentText, '250% higher');
      expect(crossing.thisMonthTotalSpend.minorUnits, 600);
      expect(crossing.projectedAnnualExtraSavings.minorUnits, 16800);

      final year = TrendsAnalyticsCalculator.compute(
        period: TrendTimePeriod.yearly,
        transactions: newYearLedger,
        categories: categories,
        budgetProgressList: const [],
        referenceDate: _noon(2026, 1, 1),
        primaryCurrencyCode: 'USD',
      );
      expect(year.periodSpend.minorUnits, 600);
      expect(year.periodDeltaPercent, -50);
      expect(year.aiCoachVariancePercentText, '50% lower');
      expect(year.aiCoachRecommendationText, 'than last year.');
      expect(year.cashFlowSeries.last.label, '2026');
      expect(year.cashFlowSeries.last.expense.minorUnits, 600);
      expect(year.cashFlowSeries[3].label, '2025');
      expect(year.cashFlowSeries[3].expense.minorUnits, 1200);
      expect(year.thisMonthTotalSpend.minorUnits, 600);
      expect(year.projectedAnnualExtraSavings.minorUnits, 16800);
    });

    test(
      'negative and zero expenses stay in the totals, and an overspent month projects nothing',
      () {
        final signed = TrendsAnalyticsCalculator.compute(
          period: TrendTimePeriod.monthly,
          transactions: [
            _tx(
              id: 'refund',
              title: 'Refund',
              type: TransactionType.expense,
              amount: '-20.00',
              categoryId: 'cat_housing',
              occurredAt: _noon(2026, 10, 10),
            ),
            _tx(
              id: 'pay',
              title: 'Pay',
              type: TransactionType.income,
              amount: '50.00',
              categoryId: 'cat_salary',
              occurredAt: _noon(2026, 10, 10),
            ),
          ],
          categories: categories,
          budgetProgressList: const [],
          referenceDate: _noon(2026, 10, 30),
        );

        expect(signed.periodSpend.minorUnits, -2000);
        expect(signed.cashFlowSeries.last.expense.minorUnits, -2000);
        expect(signed.topCategories.single.amount.minorUnits, -2000);
        expect(signed.topCategories.single.sharePercent, 0);
        expect(signed.topCategoriesCompactLabel, r'-$20');
        expect(signed.periodComparisonProgress, 0);
        expect(signed.projectedAnnualExtraSavings.minorUnits, 84000);

        final zero = TrendsAnalyticsCalculator.compute(
          period: TrendTimePeriod.monthly,
          transactions: [
            _tx(
              id: 'zero',
              title: 'Zero coffee',
              type: TransactionType.expense,
              amount: '0.00',
              categoryId: 'cat_grocery',
              occurredAt: _noon(2026, 10, 10),
            ),
          ],
          categories: categories,
          budgetProgressList: const [],
          referenceDate: _noon(2026, 10, 30),
        );
        expect(zero.periodSpend.isZero, isTrue);
        expect(zero.topCategories.single.categoryName, 'Grocery');
        expect(zero.topCategories.single.amount.isZero, isTrue);
        expect(zero.topCategories.single.sharePercent, 0);
        expect(zero.aiCoachVariancePercentText, 'unchanged');

        final overspent = TrendsAnalyticsCalculator.compute(
          period: TrendTimePeriod.monthly,
          transactions: [
            _tx(
              id: 'pay',
              title: 'Pay',
              type: TransactionType.income,
              amount: '10.00',
              categoryId: 'cat_salary',
              occurredAt: _noon(2026, 10, 2),
            ),
            _tx(
              id: 'rent',
              title: 'Rent',
              type: TransactionType.expense,
              amount: '30.00',
              categoryId: 'cat_housing',
              occurredAt: _noon(2026, 10, 3),
            ),
          ],
          categories: categories,
          budgetProgressList: const [],
          referenceDate: _noon(2026, 10, 30),
        );
        expect(overspent.periodSpend.minorUnits, 3000);
        expect(overspent.periodComparisonProgress, 1);
        expect(overspent.projectedAnnualExtraSavings.isZero, isTrue);
        expect(overspent.nextMonthTargetSavings.isZero, isTrue);
      },
    );

    test(
      'budget utilization clamps at 100% and treats a zero limit as none',
      () {
        TrendsAnalyticsSummary compute(List<BudgetProgress> budgets) {
          return TrendsAnalyticsCalculator.compute(
            period: TrendTimePeriod.yearly,
            transactions: const [],
            categories: categories,
            budgetProgressList: budgets,
            referenceDate: _noon(2026, 10, 30),
          );
        }

        final over = compute([
          _budget(spent: '150.00', limit: '100.00', categoryId: 'cat_housing'),
          _budget(spent: '50.00', limit: '0.00', categoryId: 'cat_grocery'),
        ]);
        expect(over.budgetUtilizationRatio, 1);
        expect(over.budgetUtilizationPercent, 100);

        final none = compute([
          _budget(spent: '50.00', limit: '0.00', categoryId: 'cat_housing'),
        ]);
        expect(none.budgetUtilizationRatio, 0);
        expect(none.budgetUtilizationPercent, 0);

        final credit = compute([
          _budget(spent: '-10.00', limit: '100.00', categoryId: 'cat_housing'),
        ]);
        expect(credit.budgetUtilizationRatio, 0);
        expect(credit.budgetUtilizationPercent, 0);
      },
    );

    test('formatCompactCurrency renders zero, small, and negative amounts', () {
      expect(
        TrendsAnalyticsCalculator.formatCompactCurrency(
          Money.fromDecimalString('0.00'),
        ),
        r'$0',
      );
      expect(
        TrendsAnalyticsCalculator.formatCompactCurrency(
          Money.fromDecimalString('850.00'),
        ),
        r'$850',
      );
      expect(
        TrendsAnalyticsCalculator.formatCompactCurrency(
          Money.fromDecimalString('1000.00'),
        ),
        r'$1.0k',
      );
      expect(
        TrendsAnalyticsCalculator.formatCompactCurrency(
          Money.fromDecimalString('-1500.00'),
        ),
        r'-$1.5k',
      );
    });

    test(
      'trend indicators keep the first five and name transfers and missing categories',
      () {
        const food = Category(
          id: 'cat_food',
          name: 'Food',
          type: CategoryType.expense,
          iconKey: 'restaurant',
          colorValue: 0xFF006C49,
        );
        final summary = TrendsAnalyticsCalculator.compute(
          period: TrendTimePeriod.monthly,
          transactions: [
            _tx(
              id: 'snack',
              title: 'Snack',
              type: TransactionType.expense,
              amount: '10.00',
              categoryId: 'missing',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'lunch',
              title: 'Lunch',
              type: TransactionType.expense,
              amount: '10.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'feast',
              title: 'Feast',
              type: TransactionType.expense,
              amount: '50.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'move',
              title: 'Move',
              type: TransactionType.transfer,
              amount: '5.00',
              categoryId: 'cat_food',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'pay',
              title: 'Paycheck',
              type: TransactionType.income,
              amount: '5000.00',
              categoryId: 'cat_salary',
              occurredAt: _noon(2026, 10, 30),
            ),
            _tx(
              id: 'bonus',
              title: 'Bonus',
              type: TransactionType.income,
              amount: '100.00',
              categoryId: 'cat_salary',
              occurredAt: _noon(2026, 10, 30),
            ),
          ],
          categories: const [food],
          budgetProgressList: const [],
          referenceDate: _noon(2026, 10, 30),
        );

        final indicators = summary.trendIndicators;
        expect(indicators, hasLength(5));
        expect(indicators.map((entry) => entry.transaction.title).toList(), [
          'Snack',
          'Lunch',
          'Feast',
          'Move',
          'Paycheck',
        ]);
        expect(indicators[0].categoryName, 'General');
        expect(indicators[0].iconKey, 'category');
        expect(indicators[0].statusLabel, 'Typical');
        expect(indicators[1].categoryName, 'Food');
        expect(indicators[1].statusLabel, 'Typical');
        expect(indicators[2].statusLabel, 'Larger than usual');
        expect(indicators[3].categoryName, 'Transfer');
        expect(indicators[3].iconKey, 'trending_up');
        expect(indicators[3].statusLabel, 'Typical');
        expect(indicators[4].statusLabel, 'Income');
        expect(summary.periodSpend.minorUnits, 7000);
      },
    );

    testWidgets(
      'PlainTopBar renders labeled Analysis action and triggers callback',
      (tester) async {
        var trendTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              appBar: PlainTopBar(
                title: 'ACORO',
                showTrendButton: true,
                onTrendPressed: () => trendTapped = true,
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
        expect(find.byIcon(Icons.trending_up_rounded), findsNothing);
        expect(find.byKey(const Key('top_bar_trend_button')), findsOneWidget);
        expect(find.text('Analysis'), findsOneWidget);

        await tester.tap(find.byKey(const Key('top_bar_trend_button')));
        expect(trendTapped, isTrue);
      },
    );
  });
}

DateTime _noon(int year, int month, int day) =>
    DateTime.utc(year, month, day, 12);

int _expenseMinor(List<CashFlowBucketPoint> series) {
  var total = 0;
  for (final point in series) {
    total += point.expense.minorUnits;
  }
  return total;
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
    accountId: 'acc_1',
    categoryId: categoryId,
    occurredAt: occurredAt,
    createdAt: occurredAt,
  );
}

BudgetProgress _budget({
  required String spent,
  required String limit,
  required String categoryId,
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
