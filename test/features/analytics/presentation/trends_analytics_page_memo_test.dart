import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/analytics/presentation/pages/trends_analytics_page.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_top_cards.dart';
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
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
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

  void setMonth(int year, int month) {
    emit(state.copyWith(year: year, month: month));
  }
}

class _Settings extends SettingsCubit {
  _Settings(super.repository);

  void setDark(bool enabled) {
    emit(
      state.copyWith(
        settings: state.settings.copyWith(darkModeEnabled: enabled),
      ),
    );
  }

  void setCurrency(String code) {
    emit(
      state.copyWith(
        settings: state.settings.copyWith(primaryCurrencyCode: code),
      ),
    );
  }
}

void main() {
  final rent = TransactionEntity(
    id: 'tx_rent',
    title: 'Rent',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('1000.00'),
    accountId: 'acc',
    categoryId: 'cat_housing',
    occurredAt: DateTime.now().toUtc(),
    createdAt: DateTime.now().toUtc(),
  );
  const housing = Category(
    id: 'cat_housing',
    name: 'Housing',
    type: CategoryType.expense,
    iconKey: 'home',
    colorValue: 0xFF0F766E,
  );

  testWidgets(
    'Analysis reuses its summary until the period or ledger changes',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final categories = _Categories(_MockCategoryRepository())
        ..setCategories(const [housing]);
      final transactions = _Transactions(_MockTransactionRepository())
        ..setTransactions([rent]);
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

      TrendsAnalyticsSummary summary() => tester
          .widget<PerformanceMonitorCard>(find.byType(PerformanceMonitorCard))
          .summary;

      PerformanceMonitorCard monitor() => tester.widget<PerformanceMonitorCard>(
        find.byType(PerformanceMonitorCard),
      );

      List<CashFlowBucketPoint> series() => tester
          .widget<CashFlowAnalysisCard>(find.byType(CashFlowAnalysisCard))
          .series;

      expect(find.text('Analysis'), findsOneWidget);
      expect(summary().thisMonthTotalSpend.minorUnits, 100000);
      expect(summary().periodSpend.minorUnits, 100000);
      expect(summary().period, TrendTimePeriod.weekly);
      expect(find.text('Where your money went this week'), findsOneWidget);
      expect(find.text('If this month continues'), findsNothing);
      final initialSummary = summary();
      final initialMonitor = monitor();
      final initialSeries = series();

      settings.setDark(true);
      await tester.pump();

      expect(monitor(), same(initialMonitor));
      expect(summary(), same(initialSummary));
      expect(series(), same(initialSeries));

      transactions.add(const TransactionEvent.selected('tx_rent'));
      await tester.pump();
      await tester.pump();

      expect(transactions.state.selectedTransactionId, 'tx_rent');
      expect(monitor(), isNot(same(initialMonitor)));
      expect(summary(), same(initialSummary));
      expect(series(), same(initialSeries));

      await tester.tap(find.byKey(const Key('trend_period_monthly')));
      await tester.pump();

      expect(summary().period, TrendTimePeriod.monthly);
      expect(summary(), isNot(same(initialSummary)));
      expect(find.text('Where your money went this month'), findsOneWidget);
      expect(find.text('If this month continues'), findsOneWidget);
      expect(find.text('This Month vs Last'), findsWidgets);
      expect(series(), isNot(same(initialSeries)));
      final monthlySummary = summary();

      categories.setCategories(const [
        Category(
          id: 'cat_housing',
          name: 'Rent',
          type: CategoryType.expense,
          iconKey: 'home',
          colorValue: 0xFF0F766E,
        ),
      ]);
      await tester.pump();

      expect(summary(), isNot(same(monthlySummary)));
      final afterCategory = summary();

      budgets.setMonth(2020, 1);
      await tester.pump();

      expect(summary(), isNot(same(afterCategory)));

      settings.setCurrency('EUR');
      await tester.pump();

      expect(summary().thisMonthTotalSpend.minorUnits, 0);
    },
  );
}
