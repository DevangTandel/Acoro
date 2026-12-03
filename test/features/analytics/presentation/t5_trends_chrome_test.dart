import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_bottom_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_top_cards.dart';

void main() {
  testWidgets('T5 spend status names the selected window and its dates', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: MonthSpendStatusCard(
            totalSpent: r'$6,584.00',
            windowLabel: 'this week',
            monthLabel: '1–7 Dec 2026',
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('month_spend_status_card')), findsOneWidget);
    expect(
      find.textContaining('You have spent', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining(r'$6,584.00', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('this week.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('1–7 Dec 2026'), findsOneWidget);
    expect(find.text('75.78%'), findsNothing);
  });

  testWidgets(
    'spend status still draws the budget meter when a ratio is passed',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: MonthSpendStatusCard(
              totalSpent: r'$6,584.00',
              utilizationRatio: 0.7578,
              monthLabel: 'November 2026',
            ),
          ),
        ),
      );

      expect(
        find.textContaining('this month.', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('75.78%'), findsOneWidget);
      expect(find.text('24.22%'), findsOneWidget);
    },
  );

  testWidgets('T5 donut uses coral/navy/purple legend labels', (tester) async {
    final categories = [
      CategorySpendShare(
        categoryId: '1',
        categoryName: 'Shopping',
        amount: Money.fromDecimalString('450'),
        sharePercent: 45,
        colorValue: 0xFFFF6B4A,
      ),
      CategorySpendShare(
        categoryId: '2',
        categoryName: 'Food and Drinks',
        amount: Money.fromDecimalString('350'),
        sharePercent: 35,
        colorValue: 0xFF252A32,
      ),
      CategorySpendShare(
        categoryId: '3',
        categoryName: 'Healthcare',
        amount: Money.fromDecimalString('200'),
        sharePercent: 20,
        colorValue: 0xFF7C4DFF,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: TopSpendingCategoriesCard(
            topCategories: categories,
            totalCompactLabel: r'$1.0k',
          ),
        ),
      ),
    );

    expect(
      find.byKey(const Key('top_spending_categories_card')),
      findsOneWidget,
    );
    expect(find.text('Shopping'), findsOneWidget);
    expect(find.text('45%'), findsWidgets);
    expect(find.text('Food and Drinks'), findsOneWidget);
    expect(find.text('Healthcare'), findsOneWidget);
  });

  testWidgets('a zero budget meter shows the full remainder', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: MonthSpendStatusCard(
            totalSpent: r'$0.00',
            utilizationRatio: 0,
            monthLabel: 'October 2026',
          ),
        ),
      ),
    );

    expect(find.text('100.00%'), findsOneWidget);
    expect(find.text('0.00%'), findsNothing);
  });

  testWidgets('an over-budget meter clamps at the full bar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: MonthSpendStatusCard(
            totalSpent: r'$150.00',
            utilizationRatio: 1.5,
            monthLabel: 'October 2026',
          ),
        ),
      ),
    );

    expect(find.text('100.00%'), findsOneWidget);
    expect(find.text('0.00%'), findsOneWidget);
    expect(find.text('150.00%'), findsNothing);
  });
}
