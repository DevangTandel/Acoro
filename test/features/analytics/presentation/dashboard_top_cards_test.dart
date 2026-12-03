import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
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
      expect(
        find.textContaining('15% of your Dining budget remains'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('ai_coach_view_insights_button')));
      expect(insightsTapped, isTrue);

      expect(find.text('CASH FLOW TODAY'), findsOneWidget);
      expect(find.text(r'-$45.20'), findsOneWidget);
      expect(find.text('3 Transactions'), findsOneWidget);
    },
  );

  testWidgets('HeroBalanceCarousel shows Total first then per-account cards', (
    tester,
  ) async {
    final accounts = [
      Account(
        id: 'acc_1',
        name: 'icici',
        type: AccountType.savings,
        balance: Money.fromDecimalString('15000.00'),
        iconKey: 'savings',
        createdAt: DateTime.utc(2026, 1, 1),
      ),
      Account(
        id: 'acc_2',
        name: 'ICICI CC',
        type: AccountType.creditCard,
        balance: Money.fromDecimalString('-2500.00'),
        iconKey: 'credit_card',
        createdAt: DateTime.utc(2026, 1, 2),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HeroBalanceCarousel(
            metrics: sampleMetrics,
            accounts: accounts,
            balanceKey: const Key('hero_balance'),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('hero_balance_carousel')), findsOneWidget);
    expect(find.text('Total Balance'), findsOneWidget);
    expect(find.text('icici'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('hero_account_card_acc_2')),
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('hero_balance_carousel')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('ICICI CC'), findsOneWidget);
    expect(find.byKey(const Key('hero_account_card_acc_2')), findsOneWidget);
  });

  testWidgets('hero hides the month line when nothing happened', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HeroBalanceOverviewCard(
            metrics: _metrics(
              currentBalance: Money.fromDecimalString('-25.00'),
              monthlyIncome: Money.fromDecimalString('0.00'),
              monthlyExpenses: Money.fromDecimalString('0.00'),
              activeAccountCount: 0,
            ),
          ),
        ),
      ),
    );

    expect(find.text(r'-$25.00'), findsOneWidget);
    expect(find.text('No accounts'), findsOneWidget);
    expect(find.byKey(const Key('hero_month_change_label')), findsNothing);
  });

  testWidgets('hero names a negative month and a fully spent month', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            children: [
              HeroBalanceOverviewCard(
                metrics: _metrics(
                  monthlyIncome: Money.fromDecimalString('10.00'),
                  monthlyExpenses: Money.fromDecimalString('40.00'),
                  activeAccountCount: 1,
                ),
              ),
              HeroBalanceOverviewCard(
                metrics: _metrics(
                  monthlyIncome: Money.fromDecimalString('10.00'),
                  monthlyExpenses: Money.fromDecimalString('10.00'),
                  activeAccountCount: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('\u2212\$30.00 this month'), findsOneWidget);
    expect(find.text(r'$0.00 this month'), findsOneWidget);
    expect(find.text('1 account'), findsWidgets);
  });
}

DashboardSummaryMetrics _metrics({
  Money? currentBalance,
  Money? monthlyIncome,
  Money? monthlyExpenses,
  int activeAccountCount = 3,
}) {
  return DashboardSummaryMetrics(
    currentBalance: currentBalance ?? Money.fromDecimalString('10.00'),
    monthlyIncome: monthlyIncome ?? Money.fromDecimalString('0.00'),
    monthlyExpenses: monthlyExpenses ?? Money.fromDecimalString('0.00'),
    savingsRatePercent: 0,
    netWorth: Money.fromDecimalString('10.00'),
    financialHealthScore: 0,
    aiCoachHeadline: 'Headline',
    aiCoachHighlight: 'Highlight',
    todayNetCashflow: Money.fromDecimalString('0.00'),
    todayTransactionCount: 0,
    plannedBills: const [],
    largestExpenseTitle: null,
    largestExpenseAmount: null,
    spendingTrendBars: const [0, 0, 0, 0, 0, 0],
    investmentValue: Money.fromDecimalString('0.00'),
    investmentGrowthPercent: 0,
    emergencyFundSaved: Money.fromDecimalString('0.00'),
    emergencyFundTarget: Money.fromDecimalString('0.00'),
    activeAccountCount: activeAccountCount,
  );
}
