import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_bottom_cards.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  testWidgets(
    'Phase 3: TopSpendingCategoriesCard, AiProjectedSavingPlanCard, and TrendIndicatorsSection render cleanly',
    (tester) async {
      final topCategories = [
        CategorySpendShare(
          categoryId: 'cat_housing',
          categoryName: 'Housing',
          amount: Money.fromDecimalString('1890.00'),
          sharePercent: 45,
          colorValue: 0xFF0B1C30,
        ),
        CategorySpendShare(
          categoryId: 'cat_grocery',
          categoryName: 'Grocery',
          amount: Money.fromDecimalString('1260.00'),
          sharePercent: 30,
          colorValue: 0xFF006C49,
        ),
        CategorySpendShare(
          categoryId: 'cat_travel',
          categoryName: 'Travel',
          amount: Money.fromDecimalString('1050.00'),
          sharePercent: 25,
          colorValue: 0xFFBA1A1A,
        ),
      ];

      final indicators = [
        TrendIndicatorEntry(
          transaction: TransactionEntity(
            id: 'tx_1',
            title: 'Grocery Market',
            type: TransactionType.expense,
            amount: Money.fromDecimalString('142.00'),
            accountId: 'acc_1',
            categoryId: 'cat_grocery',
            occurredAt: DateTime.utc(2026, 10, 22),
            createdAt: DateTime.utc(2026, 10, 22),
          ),
          categoryName: 'Food',
          iconKey: 'shopping_bag',
          statusLabel: 'Stabilizing',
        ),
        TrendIndicatorEntry(
          transaction: TransactionEntity(
            id: 'tx_2',
            title: 'Salary Deposit',
            type: TransactionType.income,
            amount: Money.fromDecimalString('8400.00'),
            accountId: 'acc_1',
            categoryId: 'cat_salary',
            occurredAt: DateTime.utc(2026, 10, 20),
            createdAt: DateTime.utc(2026, 10, 20),
          ),
          categoryName: 'Salary',
          iconKey: 'payments',
          statusLabel: 'Recurring',
        ),
      ];

      final summary = TrendsAnalyticsSummary(
        period: TrendTimePeriod.weekly,
        cashFlowSeries: const [],
        thisMonthTotalSpend: Money.fromDecimalString('14240.00'),
        monthOverMonthDeltaPercent: 12.4,
        monthComparisonProgress: 0.72,
        budgetUtilizationPercent: 82,
        budgetUtilizationRatio: 0.82,
        aiCoachVarianceCategory: 'entertainment',
        aiCoachVariancePercentText: '15% higher',
        aiCoachRecommendationText: 'than your 3-month average.',
        topCategoriesTotal: Money.fromDecimalString('4200.00'),
        topCategoriesCompactLabel: r'$4.2k',
        topCategories: topCategories,
        projectedAnnualExtraSavings: Money.fromDecimalString('3400.00'),
        nextMonthTargetSavings: Money.fromDecimalString('5000.00'),
        confidenceScorePercent: 94,
        trendIndicators: indicators,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  TopSpendingCategoriesCard(
                    topCategories: summary.topCategories,
                    totalCompactLabel: summary.topCategoriesCompactLabel,
                  ),
                  AiProjectedSavingPlanCard(summary: summary),
                  TrendIndicatorsSection(
                    indicators: summary.trendIndicators,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // TopSpendingCategoriesCard assertions
      expect(find.text('TOP SPENDING CATEGORIES'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text(r'$4.2k'), findsOneWidget);
      expect(find.text('Housing'), findsOneWidget);
      expect(find.text('45%'), findsOneWidget);
      expect(find.text('Grocery'), findsOneWidget);
      expect(find.text('30%'), findsOneWidget);
      expect(find.text('Travel'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);

      // AiProjectedSavingPlanCard assertions
      expect(find.text('If this month continues'), findsOneWidget);
      expect(find.text(r'$5,000.00'), findsOneWidget);
      expect(find.text('Next month at this pace'), findsOneWidget);
      expect(find.text('94%'), findsNothing);

      // TrendIndicatorsSection still available as a widget (not on Trends page)
      expect(find.text('Trend Indicators'), findsOneWidget);
      expect(find.text('View Detailed Log'), findsOneWidget);
      expect(find.text('Grocery Market'), findsOneWidget);
      expect(find.text(r'-$142.00'), findsOneWidget);
      expect(find.text('Stabilizing'), findsOneWidget);
      expect(find.text('Salary Deposit'), findsOneWidget);
      expect(find.text(r'+$8,400.00'), findsOneWidget);
    },
  );
}
