import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_top_cards.dart';

void main() {
  testWidgets(
    'Phase 2: TrendPeriodSelector, CashFlowAnalysisCard, and PerformanceMonitorCard render and switch periods',
    (tester) async {
      var selected = TrendTimePeriod.weekly;

      final sampleSummary = TrendsAnalyticsSummary(
        period: TrendTimePeriod.weekly,
        cashFlowSeries: [
          for (final day in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
            CashFlowBucketPoint(
              label: day,
              income: Money.fromDecimalString('500.00'),
              expense: Money.fromDecimalString('200.00'),
            ),
        ],
        periodSpend: Money.fromDecimalString('14240.00'),
        periodRangeLabel: '26 Oct – 1 Nov 2026',
        spendWindowLabel: 'this week',
        comparisonTitle: 'This Week vs Last',
        comparedWithLabel: 'COMPARED TO LAST WEEK',
        periodDeltaPercent: 12.4,
        periodComparisonProgress: 0.72,
        budgetMonthLabel: 'October budget',
        thisMonthTotalSpend: Money.fromDecimalString('14240.00'),
        monthOverMonthDeltaPercent: 12.4,
        monthComparisonProgress: 0.72,
        budgetUtilizationPercent: 82,
        budgetUtilizationRatio: 0.82,
        aiCoachVarianceCategory: 'entertainment',
        aiCoachVariancePercentText: '15% higher',
        aiCoachRecommendationText:
            'than your 3-month average. Consider adjusting your weekend budget.',
        topCategoriesTotal: Money.fromDecimalString('4200.00'),
        topCategoriesCompactLabel: r'$4.2k',
        topCategories: const [],
        projectedAnnualExtraSavings: Money.fromDecimalString('3400.00'),
        nextMonthTargetSavings: Money.fromDecimalString('5000.00'),
        confidenceScorePercent: 94,
        trendIndicators: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  TrendPeriodSelector(
                    selectedPeriod: selected,
                    onPeriodChanged: (p) => selected = p,
                  ),
                  CashFlowAnalysisCard(series: sampleSummary.cashFlowSeries),
                  PerformanceMonitorCard(summary: sampleSummary),
                ],
              ),
            ),
          ),
        ),
      );

      // Period selector assertions
      expect(find.text('Weekly'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Yearly'), findsOneWidget);
      await tester.tap(find.byKey(const Key('trend_period_monthly')));
      expect(selected, TrendTimePeriod.monthly);

      // CashFlowAnalysisCard assertions
      expect(find.text('CASH FLOW ANALYSIS'), findsOneWidget);
      expect(find.text('Income'), findsOneWidget);
      expect(find.text('Expenses'), findsOneWidget);
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);

      // PerformanceMonitorCard assertions
      expect(find.text('THIS WEEK VS LAST'), findsOneWidget);
      expect(find.text('This Week vs Last'), findsWidgets);
      expect(find.text(r'$14,240.00'), findsOneWidget);
      expect(find.text('+12.4%'), findsOneWidget);
      expect(find.text('October budget'), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);
      expect(find.text('COMPARED TO LAST WEEK'), findsOneWidget);
    },
  );

  testWidgets('period delta keeps a leading minus and a plus for zero', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                PerformanceMonitorCard(
                  summary: _monitorSummary(periodDeltaPercent: -12.4),
                ),
                PerformanceMonitorCard(
                  summary: _monitorSummary(periodDeltaPercent: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('-12.4%'), findsOneWidget);
    expect(find.text('+0.0%'), findsOneWidget);
  });
}

TrendsAnalyticsSummary _monitorSummary({required double periodDeltaPercent}) {
  return TrendsAnalyticsSummary(
    period: TrendTimePeriod.weekly,
    cashFlowSeries: const [],
    periodSpend: Money.fromDecimalString('0.00'),
    periodRangeLabel: '7\u201313 Dec 2026',
    spendWindowLabel: 'this week',
    comparisonTitle: 'This Week vs Last',
    comparedWithLabel: 'COMPARED TO LAST WEEK',
    periodDeltaPercent: periodDeltaPercent,
    periodComparisonProgress: 0,
    budgetMonthLabel: 'December budget',
    thisMonthTotalSpend: Money.fromDecimalString('0.00'),
    monthOverMonthDeltaPercent: 0,
    monthComparisonProgress: 0,
    budgetUtilizationPercent: 0,
    budgetUtilizationRatio: 0,
    aiCoachVarianceCategory: 'spending',
    aiCoachVariancePercentText: 'unchanged',
    aiCoachRecommendationText: '— no expenses recorded this week.',
    topCategoriesTotal: Money.fromDecimalString('0.00'),
    topCategoriesCompactLabel: r'$0',
    topCategories: const [],
    projectedAnnualExtraSavings: Money.fromDecimalString('0.00'),
    nextMonthTargetSavings: Money.fromDecimalString('0.00'),
    confidenceScorePercent: 0,
    trendIndicators: const [],
  );
}
