import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/analytics/presentation/pages/trends_analytics_page.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_top_cards.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

class _MockBudgetRepository extends Mock implements BudgetRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _Categories extends CategoryCubit {
  _Categories(super.repository);

  void setCategories(List<Category> categories) {
    emit(state.copyWith(categories: categories));
  }
}

class _Transactions extends TransactionBloc {
  _Transactions(TransactionRepository repository)
    : super(
        repository,
        RecurringTransactionMaterializer(repository),
        RecurringLocalReminderService(repository),
      );

  void setTransactions(List<TransactionEntity> transactions) {
    emit(state.copyWith(allTransactions: transactions));
  }
}

class _Budgets extends BudgetCubit {
  _Budgets(super.repository);

  void setBudget({
    required int year,
    required int month,
    required List<BudgetEntity> budgets,
  }) {
    emit(state.copyWith(year: year, month: month, budgets: budgets));
  }
}

class _Settings extends SettingsCubit {
  _Settings(super.repository);
}

void main() {
  const housing = Category(
    id: 'cat_housing',
    name: 'Housing',
    type: CategoryType.expense,
    iconKey: 'home',
    colorValue: 0xFF0F766E,
  );

  testWidgets('an empty ledger hides the period chips', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final categories = _Categories(_MockCategoryRepository())
      ..setCategories(const []);
    final transactions = _Transactions(_MockTransactionRepository())
      ..setTransactions(const []);
    final budgets = _Budgets(_MockBudgetRepository());
    final settings = _Settings(_MockSettingsRepository());
    addTearDown(categories.close);
    addTearDown(transactions.close);
    addTearDown(budgets.close);
    addTearDown(settings.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<CategoryCubit>.value(value: categories),
            BlocProvider<TransactionBloc>.value(value: transactions),
            BlocProvider<BudgetCubit>.value(value: budgets),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: const TrendsAnalyticsPage(),
        ),
      ),
    );

    expect(find.text('Analysis'), findsOneWidget);
    expect(
      find.text('Charts stay empty until you log activity'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('analysis_empty_title')), findsOneWidget);
    expect(find.text('No activity to analyze yet'), findsOneWidget);
    expect(find.byKey(const Key('trend_period_weekly')), findsNothing);
    expect(find.byType(MonthSpendStatusCard), findsNothing);
  });

  testWidgets(
    'Analysis keeps the labeled budget percent and omits the spend-card bar',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // The page clocks itself. The budget month has to be that same local
      // month; there is no referenceDate seam on TrendsAnalyticsPage.
      final now = DateTime.now();
      final local = now.toLocal();
      final categories = _Categories(_MockCategoryRepository())
        ..setCategories(const [housing]);
      final transactions = _Transactions(_MockTransactionRepository())
        ..setTransactions([
          TransactionEntity(
            id: 'tx_rent',
            title: 'Rent',
            type: TransactionType.expense,
            amount: Money.fromDecimalString('75.78'),
            accountId: 'acc',
            categoryId: 'cat_housing',
            occurredAt: now.toUtc(),
            createdAt: now.toUtc(),
          ),
        ]);
      final budgets = _Budgets(_MockBudgetRepository())
        ..setBudget(
          year: local.year,
          month: local.month,
          budgets: [
            BudgetEntity(
              id: 'budget_housing',
              categoryId: 'cat_housing',
              limitAmount: Money.fromDecimalString('100.00'),
              year: local.year,
              month: local.month,
              updatedAt: DateTime.utc(2026, 1, 1, 12),
            ),
          ],
        );
      final settings = _Settings(_MockSettingsRepository());
      addTearDown(categories.close);
      addTearDown(transactions.close);
      addTearDown(budgets.close);
      addTearDown(settings.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<CategoryCubit>.value(value: categories),
              BlocProvider<TransactionBloc>.value(value: transactions),
              BlocProvider<BudgetCubit>.value(value: budgets),
              BlocProvider<SettingsCubit>.value(value: settings),
            ],
            child: const TrendsAnalyticsPage(),
          ),
        ),
      );

      MonthSpendStatusCard spendCard() => tester.widget<MonthSpendStatusCard>(
        find.byType(MonthSpendStatusCard),
      );
      int budgetPercent() => tester
          .widget<PerformanceMonitorCard>(find.byType(PerformanceMonitorCard))
          .summary
          .budgetUtilizationPercent;

      expect(find.text('Income, expenses, and top categories'), findsOneWidget);
      expect(spendCard().utilizationRatio, isNull);
      expect(budgetPercent(), 76);
      expect(find.text('76%'), findsOneWidget);
      expect(find.text('75.78%'), findsNothing);
      expect(find.text('24.22%'), findsNothing);

      await tester.tap(find.byKey(const Key('trend_period_yearly')));
      await tester.pump();

      expect(spendCard().utilizationRatio, isNull);
      expect(budgetPercent(), 76);
      expect(
        tester
            .widget<PerformanceMonitorCard>(find.byType(PerformanceMonitorCard))
            .summary
            .period,
        TrendTimePeriod.yearly,
      );
      expect(find.text('75.78%'), findsNothing);
      expect(find.text('24.22%'), findsNothing);
    },
  );
}
