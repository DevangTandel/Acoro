import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_middle_cards.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';

void main() {
  testWidgets(
    'Phase 4: PlanningAndBillsSection, BudgetProgressSummaryCard, and GoalsAndWealthCard render all details',
    (tester) async {
      final plannedBills = [
        PlannedBillItem(
          title: 'Credit Card Due',
          amount: Money.fromDecimalString('1250.00'),
          dueLabel: 'Payment due',
          iconKey: 'credit_card',
          isUrgent: true,
        ),
        PlannedBillItem(
          title: 'Car EMI',
          amount: Money.fromDecimalString('450.00'),
          dueLabel: 'Payment due',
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
                    largestExpenseFormatted:
                        sampleMetrics.largestExpenseAmount?.format(),
                  ),
                  GoalsAndWealthCard(metrics: sampleMetrics),
                ],
              ),
            ),
          ),
        ),
      );

      // Credit & loans assertions
      expect(find.text('Credit & loans'), findsOneWidget);
      expect(find.text('Credit Card Due'), findsOneWidget);
      expect(find.text('Payment due'), findsWidgets);
      expect(find.text('Car EMI'), findsOneWidget);
      expect(find.text('2 Bills'), findsOneWidget);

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
}
