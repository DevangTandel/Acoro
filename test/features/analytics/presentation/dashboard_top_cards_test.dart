import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_top_cards.dart';

void main() {
  final sampleMetrics = DashboardSummaryMetrics(
    currentBalance: Money.fromDecimalString('42650.00'),
    monthlyIncome: Money.fromDecimalString('8400.00'),
    monthlyExpenses: Money.fromDecimalString('3120.45'),
    savingsRatePercent: 62.8,
    netWorth: Money.fromDecimalString('124500.00'),
    financialHealthScore: 88,
    aiCoachHeadline: '15% of your Dining budget remains.',
    aiCoachHighlight: r'On track to save $400 extra.',
    todayNetCashflow: Money.fromDecimalString('-45.20'),
    todayTransactionCount: 3,
    plannedBills: const [],
    largestExpenseTitle: 'Rent',
    largestExpenseAmount: Money.fromDecimalString('2400.00'),
    spendingTrendBars: const [0.3, 0.5, 0.9, 0.4, 0.7, 0.5],
    investmentValue: Money.fromDecimalString('65240.50'),
    investmentGrowthPercent: 4.2,
    emergencyFundSaved: Money.fromDecimalString('8000.00'),
    emergencyFundTarget: Money.fromDecimalString('10000.00'),
    activeAccountCount: 3,
  );

  testWidgets(
    'T3: glass Total Balance hero, AiCoachInsightCard, and TodayCashflowBanner render',
    (tester) async {
      var insightsTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  HeroBalanceOverviewCard(
                    metrics: sampleMetrics,
                    balanceKey: const Key('hero_balance'),
                  ),
                  AiCoachInsightCard(
                    headline: sampleMetrics.aiCoachHeadline,
                    highlight: sampleMetrics.aiCoachHighlight,
                    onViewInsightsTap: () => insightsTapped = true,
                  ),
                  TodayCashflowBanner.fromMetrics(metrics: sampleMetrics),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Total Balance'), findsOneWidget);
      expect(find.byKey(const Key('hero_balance_glass_card')), findsOneWidget);
      expect(find.text(r'$42,650.00'), findsOneWidget);
      expect(find.text('3 accounts'), findsOneWidget);
      expect(find.text(r'+$5,279.55 this month'), findsOneWidget);
      expect(find.textContaining('••••'), findsNothing);

      expect(find.text('INSIGHTS'), findsOneWidget);
      expect(find.textContaining('AI'), findsNothing);
      expect(find.textContaining('15% of your Dining budget remains'), findsOneWidget);
      await tester.tap(find.byKey(const Key('ai_coach_view_insights_button')));
      expect(insightsTapped, isTrue);

      expect(find.text('CASH FLOW TODAY'), findsOneWidget);
      expect(find.text(r'-$45.20'), findsOneWidget);
      expect(find.text('3 Transactions'), findsOneWidget);
    },
  );
}
