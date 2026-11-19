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
      expect(summary.aiCoachVariancePercentText, 'new this month');
      expect(summary.monthOverMonthDeltaPercent, 0.0);

      // Net savings this month = 8400 - 4200 = 4200 → annualize ×12
      expect(summary.projectedAnnualExtraSavings.minorUnits, 4200 * 100 * 12);
      expect(summary.nextMonthTargetSavings.minorUnits, 4200 * 100);
      // Confidence score is unused in UI — always 0 (honesty pass).
      expect(summary.confidenceScorePercent, 0);
    });

    test('empty activity uses zeros — no fake MoM, projected, or confidence', () {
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
    });

    testWidgets('PlainTopBar renders labeled Analysis action and triggers callback', (tester) async {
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
    });
  });
}
