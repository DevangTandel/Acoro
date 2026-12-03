import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/pages/dashboard_page.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_top_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/monthly_spend_chart_card.dart';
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

class _MockAccountRepository extends Mock implements AccountRepository {}

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

class _MockBudgetRepository extends Mock implements BudgetRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _Accounts extends AccountBloc {
  _Accounts(super.repository);

  void setAccounts(List<Account> accounts) {
    emit(state.copyWith(accounts: accounts));
  }
}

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
  final account = Account(
    id: 'acc_checking',
    name: 'Checking',
    type: AccountType.bankAccount,
    balance: Money.fromDecimalString('45280.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );
  final rent = TransactionEntity(
    id: 'tx_rent',
    title: 'Rent',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('1000.00'),
    accountId: account.id,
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
    'dark mode and an equal ledger reuse Home metrics without rescanning bars',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final accounts = _Accounts(_MockAccountRepository())
        ..setAccounts([account]);
      final categories = _Categories(_MockCategoryRepository())
        ..setCategories(const [housing]);
      final transactions = _Transactions(_MockTransactionRepository())
        ..setTransactions([rent]);
      final budgets = _Budgets(_MockBudgetRepository());
      final settings = _Settings(_MockSettingsRepository());
      addTearDown(accounts.close);
      addTearDown(categories.close);
      addTearDown(transactions.close);
      addTearDown(budgets.close);
      addTearDown(settings.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AccountBloc>.value(value: accounts),
              BlocProvider<CategoryCubit>.value(value: categories),
              BlocProvider<TransactionBloc>.value(value: transactions),
              BlocProvider<BudgetCubit>.value(value: budgets),
              BlocProvider<SettingsCubit>.value(value: settings),
            ],
            child: const DashboardPage(),
          ),
        ),
      );

      DashboardSummaryMetrics metrics() => tester
          .widget<HeroBalanceCarousel>(find.byType(HeroBalanceCarousel))
          .metrics;

      HeroBalanceCarousel carousel() =>
          tester.widget<HeroBalanceCarousel>(find.byType(HeroBalanceCarousel));

      MonthlySpendBarChartCardState chart() =>
          tester.state<MonthlySpendBarChartCardState>(
            find.byType(MonthlySpendBarChartCard),
          );

      expect(find.text('Home'), findsOneWidget);
      expect(find.text(r'$45,280.00'), findsWidgets);
      final initialMetrics = metrics();
      final initialCarousel = carousel();
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 1);

      settings.setDark(true);
      await tester.pump();

      expect(carousel(), same(initialCarousel));
      expect(metrics(), same(initialMetrics));
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 1);

      transactions.add(const TransactionEvent.selected('tx_rent'));
      await tester.pump();
      await tester.pump();

      expect(transactions.state.selectedTransactionId, 'tx_rent');

      expect(carousel(), isNot(same(initialCarousel)));
      expect(metrics(), same(initialMetrics));
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 1);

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

      expect(metrics(), isNot(same(initialMetrics)));
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 1);
      final afterCategory = metrics();

      budgets.setMonth(2020, 1);
      await tester.pump();

      expect(metrics(), isNot(same(afterCategory)));
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 1);

      settings.setCurrency('EUR');
      await tester.pump();

      expect(metrics().currentBalance.minorUnits, 0);
      expect(chart().yearScanCount, 1);
      expect(chart().barScanCount, 2);

      transactions.setTransactions([
        rent,
        TransactionEntity(
          id: 'tx_coffee',
          title: 'Coffee',
          type: TransactionType.expense,
          amount: Money.fromDecimalString('5.00'),
          accountId: account.id,
          occurredAt: DateTime.now().toUtc(),
          createdAt: DateTime.now().toUtc(),
        ),
      ]);
      await tester.pump();

      expect(chart().yearScanCount, 2);
      expect(chart().barScanCount, 3);
    },
  );
}
