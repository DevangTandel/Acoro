import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_middle_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/upcoming_bills_sheet.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';

PlannedBillItem _recurring(String title, String due, {bool urgent = false}) =>
    PlannedBillItem(
      title: title,
      amount: Money.fromDecimalString('10.00'),
      dueLabel: due,
      iconKey: 'event_repeat',
      isUrgent: urgent,
      kind: PlannedBillKind.recurring,
    );

PlannedBillItem _liability(String title, String accountId) => PlannedBillItem(
  title: title,
  amount: Money.fromDecimalString('450.00'),
  dueLabel: 'Balance owed',
  iconKey: 'credit_card',
  isUrgent: true,
  accountId: accountId,
);

Future<void> _pumpSection(
  WidgetTester tester,
  List<PlannedBillItem> bills, {
  VoidCallback? onSetUp,
  VoidCallback? onViewAll,
  ValueChanged<PlannedBillItem>? onBillTap,
  ValueChanged<PlannedBillItem>? onBillAction,
  PlannedBillItem? nextRecurringBill,
  int otherCurrencyBillCount = 0,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: PlanningAndBillsSection(
            plannedBills: bills,
            nextRecurringBill: nextRecurringBill,
            otherCurrencyBillCount: otherCurrencyBillCount,
            onSetUpRepeatTap: onSetUp,
            onViewAllTap: onViewAll,
            onBillTap: onBillTap,
            onBillAction: onBillAction,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('PlanningAndBillsSection', () {
    testWidgets('empty shows honest empty state and set-up action', (
      tester,
    ) async {
      var tapped = false;
      await _pumpSection(tester, const [], onSetUp: () => tapped = true);

      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('No bills due in the next 7 days'), findsOneWidget);
      expect(find.text('CREDIT & LOANS'), findsNothing);
      await tester.tap(find.byKey(const Key('dashboard_no_bills_due')));
      expect(tapped, isTrue);
    });

    testWidgets('recurring rows render under Due soon', (tester) async {
      await _pumpSection(tester, [
        _recurring('Rent', 'Due tomorrow', urgent: true),
        _recurring('Streaming', 'Due Nov 3'),
      ]);

      expect(find.byKey(const Key('dashboard_due_soon')), findsOneWidget);
      expect(find.text('Rent'), findsOneWidget);
      expect(find.text('Due tomorrow'), findsOneWidget);
      expect(find.text('Streaming'), findsOneWidget);
      expect(find.byKey(const Key('dashboard_no_bills_due')), findsNothing);
      expect(find.byKey(const Key('dashboard_credit_loans')), findsNothing);
    });

    testWidgets('caps due-soon rows and +N more opens View all', (
      tester,
    ) async {
      var viewed = 0;
      await _pumpSection(tester, [
        for (var i = 0; i < 7; i++) _recurring('Bill $i', 'Due Nov ${i + 1}'),
      ], onViewAll: () => viewed++);

      expect(find.text('Bill 0'), findsOneWidget);
      expect(find.text('Bill 4'), findsOneWidget);
      expect(find.text('Bill 5'), findsNothing);
      expect(find.text('+2 more due soon'), findsOneWidget);
      await tester.tap(find.text('+2 more due soon'));
      expect(viewed, 1);
    });

    testWidgets('header shows View all only when there are bills', (
      tester,
    ) async {
      var viewed = 0;
      await _pumpSection(tester, const [], onViewAll: () => viewed++);
      expect(find.text('View all'), findsNothing);

      await _pumpSection(tester, [
        _recurring('Rent', 'Due tomorrow'),
      ], onViewAll: () => viewed++);
      expect(find.text('View all'), findsOneWidget);
      await tester.tap(find.text('View all'));
      expect(viewed, 1);
    });

    testWidgets('tapping a row reports that bill', (tester) async {
      PlannedBillItem? tapped;
      final rent = PlannedBillItem(
        title: 'Rent',
        amount: Money.fromDecimalString('10.00'),
        dueLabel: 'Due tomorrow',
        iconKey: 'event_repeat',
        kind: PlannedBillKind.recurring,
        transactionId: 'tx_rent',
      );
      await _pumpSection(tester, [rent], onBillTap: (b) => tapped = b);

      await tester.tap(find.text('Rent'));
      expect(tapped?.transactionId, 'tx_rent');
    });

    testWidgets('liability rows offer Log payment; recurring rows do not', (
      tester,
    ) async {
      PlannedBillItem? acted;
      PlannedBillItem? tapped;
      await _pumpSection(
        tester,
        [
          _recurring('Rent', 'Due tomorrow'),
          _liability('Visa Due', 'acc_visa'),
        ],
        onBillTap: (b) => tapped = b,
        onBillAction: (b) => acted = b,
      );

      expect(find.text('Log payment'), findsOneWidget);
      await tester.tap(find.byKey(const Key('bill_action_acc_visa')));
      expect(acted?.accountId, 'acc_visa');
      expect(tapped, isNull, reason: 'action must not trigger the row tap');
    });

    testWidgets('empty state names the next bill when one exists', (
      tester,
    ) async {
      PlannedBillItem? tapped;
      final next = PlannedBillItem(
        title: 'Rent',
        amount: Money.fromDecimalString('1200.00'),
        dueLabel: 'Due Dec 1',
        iconKey: 'event_repeat',
        kind: PlannedBillKind.recurring,
        transactionId: 'tx_rent',
      );
      await _pumpSection(
        tester,
        const [],
        nextRecurringBill: next,
        onSetUp: () => fail('should not offer set-up when bills exist'),
        onBillTap: (b) => tapped = b,
      );

      expect(find.text('No bills due in the next 7 days'), findsOneWidget);
      expect(find.text('Next: Rent · Dec 1'), findsOneWidget);
      expect(find.text('Set up'), findsNothing);
      await tester.tap(find.byKey(const Key('dashboard_no_bills_due')));
      expect(tapped?.transactionId, 'tx_rent');
    });

    testWidgets('notes bills hidden because of another currency', (
      tester,
    ) async {
      await _pumpSection(tester, const [], otherCurrencyBillCount: 2);
      expect(
        find.byKey(const Key('dashboard_other_currency_bills')),
        findsOneWidget,
      );
      expect(find.textContaining('2 more bills'), findsOneWidget);

      await _pumpSection(tester, const []);
      expect(
        find.byKey(const Key('dashboard_other_currency_bills')),
        findsNothing,
      );
    });
  });

  group('UpcomingBillsSheet', () {
    Future<void> pumpSheet(
      WidgetTester tester,
      List<PlannedBillItem> bills, {
      ValueChanged<PlannedBillItem>? onBillTap,
      ValueChanged<PlannedBillItem>? onBillAction,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showUpcomingBillsSheet(
                  context,
                  bills: bills,
                  onBillTap: onBillTap,
                  onBillAction: onBillAction,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('lists every bill uncapped', (tester) async {
      await pumpSheet(tester, [
        for (var i = 0; i < 7; i++) _recurring('Bill $i', 'Due Nov ${i + 1}'),
        _liability('Visa Due', 'acc_visa'),
      ]);

      expect(find.byKey(const Key('upcoming_bills_sheet')), findsOneWidget);
      for (var i = 0; i < 7; i++) {
        expect(find.text('Bill $i'), findsOneWidget);
      }
      expect(find.text('Visa Due'), findsOneWidget);
    });

    testWidgets('tap closes the sheet then forwards the bill', (tester) async {
      PlannedBillItem? tapped;
      await pumpSheet(tester, [
        _recurring('Rent', 'Due tomorrow'),
      ], onBillTap: (b) => tapped = b);

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('upcoming_bills_sheet')), findsNothing);
      expect(tapped?.title, 'Rent');
    });

    testWidgets('Log payment closes the sheet then forwards the bill', (
      tester,
    ) async {
      PlannedBillItem? acted;
      await pumpSheet(tester, [
        _liability('Visa Due', 'acc_visa'),
      ], onBillAction: (b) => acted = b);

      await tester.tap(find.byKey(const Key('bill_action_acc_visa')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('upcoming_bills_sheet')), findsNothing);
      expect(acted?.accountId, 'acc_visa');
    });
  });

  testWidgets(
    'Phase 4: PlanningAndBillsSection, BudgetProgressSummaryCard, and GoalsAndWealthCard render all details',
    (tester) async {
      final plannedBills = [
        PlannedBillItem(
          title: 'Credit Card Due',
          amount: Money.fromDecimalString('1250.00'),
          dueLabel: 'Balance owed',
          iconKey: 'credit_card',
          isUrgent: true,
        ),
        PlannedBillItem(
          title: 'Car EMI',
          amount: Money.fromDecimalString('450.00'),
          dueLabel: 'Balance owed',
          iconKey: 'directions_car',
        ),
      ];

      final categoriesById = {
        'cat_food': const Category(
          id: 'cat_food',
          name: 'Food & Dining',
          type: CategoryType.expense,
          iconKey: 'restaurant',
          colorValue: 0xFF006C49,
        ),
        'cat_shop': const Category(
          id: 'cat_shop',
          name: 'Shopping',
          type: CategoryType.expense,
          iconKey: 'shopping_bag',
          colorValue: 0xFFBA1A1A,
        ),
      };

      final budgetProgress = [
        BudgetProgress(
          budget: BudgetEntity.createId(
            year: 2026,
            month: 10,
            categoryId: 'cat_food',
            limitAmount: Money.fromDecimalString('1200.00'),
          ),
          spentAmount: Money.fromDecimalString('840.00'),
        ),
        BudgetProgress(
          budget: BudgetEntity.createId(
            year: 2026,
            month: 10,
            categoryId: 'cat_shop',
            limitAmount: Money.fromDecimalString('1000.00'),
          ),
          spentAmount: Money.fromDecimalString('1105.00'),
        ),
      ];

      final sampleMetrics = DashboardSummaryMetrics(
        currentBalance: Money.fromDecimalString('42650.00'),
        monthlyIncome: Money.fromDecimalString('8400.00'),
        monthlyExpenses: Money.fromDecimalString('3120.45'),
        savingsRatePercent: 62.8,
        netWorth: Money.fromDecimalString('124500.00'),
        financialHealthScore: 88,
        aiCoachHeadline: 'Headline',
        aiCoachHighlight: 'Highlight',
        todayNetCashflow: Money.fromDecimalString('-45.20'),
        todayTransactionCount: 3,
        plannedBills: plannedBills,
        largestExpenseTitle: 'Rent',
        largestExpenseAmount: Money.fromDecimalString('2400.00'),
        spendingTrendBars: const [0.3, 0.5, 0.9, 0.4, 0.7, 0.5],
        investmentValue: Money.fromDecimalString('65240.50'),
        investmentGrowthPercent: 0.0,
        emergencyFundSaved: Money.fromDecimalString('8000.00'),
        emergencyFundTarget: Money.fromDecimalString('10000.00'),
        activeAccountCount: 2,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  PlanningAndBillsSection(plannedBills: plannedBills),
                  BudgetProgressSummaryCard(
                    budgetProgressList: budgetProgress,
                    categoriesById: categoriesById,
                    spendingTrendBars: sampleMetrics.spendingTrendBars,
                    largestExpenseTitle: sampleMetrics.largestExpenseTitle,
                    largestExpenseFormatted: sampleMetrics.largestExpenseAmount
                        ?.format(),
                  ),
                  GoalsAndWealthCard(metrics: sampleMetrics),
                ],
              ),
            ),
          ),
        ),
      );

      // Upcoming section: no recurring bills → empty card; liabilities listed.
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.byKey(const Key('dashboard_no_bills_due')), findsOneWidget);
      expect(find.text('CREDIT & LOANS'), findsOneWidget);
      expect(find.text('Credit Card Due'), findsOneWidget);
      expect(find.text('Balance owed'), findsWidgets);
      expect(find.text('Car EMI'), findsOneWidget);

      // Budget Progress assertions
      expect(find.text('Budget Progress'), findsOneWidget);
      expect(find.text('Food & Dining'), findsOneWidget);
      expect(find.text('Shopping'), findsOneWidget);
      expect(find.text(r'Over budget by $105.00'), findsOneWidget);
      expect(find.text(r'Rent ($2,400.00)'), findsOneWidget);

      // Goals & Wealth assertions (growth pill hidden when percent is 0)
      expect(find.text('Goals & Wealth'), findsOneWidget);
      expect(find.text(r'$65,240.50'), findsOneWidget);
      expect(find.text('+0.0%'), findsNothing);
      expect(find.text('Cash buffer (est.)'), findsOneWidget);
      expect(find.text('80% of estimate'), findsOneWidget);
    },
  );

  testWidgets('a zero emergency target hides the cash buffer', (tester) async {
    final metrics = DashboardSummaryMetrics(
      currentBalance: Money.fromDecimalString('0.00'),
      monthlyIncome: Money.fromDecimalString('0.00'),
      monthlyExpenses: Money.fromDecimalString('0.00'),
      savingsRatePercent: 0,
      netWorth: Money.fromDecimalString('0.00'),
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
      investmentGrowthPercent: -2.5,
      emergencyFundSaved: Money.fromDecimalString('0.00'),
      emergencyFundTarget: Money.fromDecimalString('0.00'),
      activeAccountCount: 0,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: GoalsAndWealthCard(metrics: metrics)),
      ),
    );

    expect(find.text('Investment Value'), findsOneWidget);
    expect(find.text(r'$0.00'), findsOneWidget);
    expect(find.text('-2.5%'), findsOneWidget);
    expect(find.text('+0.0%'), findsNothing);
    expect(find.text('Cash buffer (est.)'), findsNothing);
  });
}
