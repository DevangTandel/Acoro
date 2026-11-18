import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/horizontal_week_calendar_strip.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/widgets/category_budget_highlight_card.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';

void main() {
  testWidgets('T4 week strip highlights selected day in coral', (tester) async {
    DateTime? tapped;
    final selected = DateTime(2026, 11, 18);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HorizontalWeekCalendarStrip(
            selectedDate: selected,
            onDateSelected: (d) => tapped = d,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('week_calendar_strip')), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);

    await tester.tap(find.text('17'));
    await tester.pump();
    expect(tapped?.day, 17);
  });

  testWidgets('T4 category budget highlight shows spend, limit, percent',
      (tester) async {
    final budget = BudgetEntity.createId(
      year: 2026,
      month: 11,
      categoryId: 'food',
      limitAmount: Money.fromDecimalString('1000.00'),
    );
    final progress = BudgetProgress(
      budget: budget,
      spentAmount: Money.fromDecimalString('757.80'),
    );
    const category = Category(
      id: 'food',
      name: 'Food And Drinks',
      iconKey: 'restaurant',
      type: CategoryType.expense,
      colorValue: 0xFFFF6B4A,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: CategoryBudgetHighlightCard(
            progress: progress,
            category: category,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('category_budget_highlight_card')), findsOneWidget);
    expect(find.text('Food And Drinks'), findsOneWidget);
    expect(find.text('Total Spend'), findsOneWidget);
    expect(find.text('Total Budget'), findsOneWidget);
    expect(find.text('75.78%'), findsOneWidget);
  });
}
