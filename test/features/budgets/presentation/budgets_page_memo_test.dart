import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_top_cards.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/pages/budgets_page.dart';
import 'package:ispend/features/budgets/presentation/widgets/category_budget_highlight_card.dart';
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

  void setBudgets(List<BudgetEntity> budgets) {
    emit(state.copyWith(budgets: budgets));
  }

  void setMonth(int year, int month) {
    emit(state.copyWith(year: year, month: month));
  }

  @override
  Future<int> countBudgetsInPreviousMonth() async => 0;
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
  final now = DateTime.now();
  final rent = TransactionEntity(
    id: 'tx_rent',
    title: 'Rent',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('100.00'),
    accountId: 'acc',
    categoryId: 'cat_housing',
    occurredAt: now.toUtc(),
    createdAt: now.toUtc(),
  );
  final housingBudget = BudgetEntity(
    id: 'b_housing',
    categoryId: 'cat_housing',
    year: now.year,
    month: now.month,
    limitAmount: Money.fromDecimalString('500.00'),
    updatedAt: now.toUtc(),
  );
  const housing = Category(
    id: 'cat_housing',
    name: 'Housing',
    type: CategoryType.expense,
    iconKey: 'home',
    colorValue: 0xFF0F766E,
  );

  testWidgets(
    'Budgets computes progress once and reuses it until the month or ledger changes',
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
      final budgets = _Budgets(_MockBudgetRepository())
        ..setBudgets([housingBudget]);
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
            child: const BudgetsPage(),
          ),
        ),
      );
      await tester.pump();

      BudgetProgress progress() => tester
          .widget<CategoryBudgetHighlightCard>(
            find.byType(CategoryBudgetHighlightCard),
          )
          .progress;

      CategoryBudgetHighlightCard card() =>
          tester.widget<CategoryBudgetHighlightCard>(
            find.byType(CategoryBudgetHighlightCard),
          );

      String totalSpent() => tester
          .widget<MonthSpendStatusCard>(find.byType(MonthSpendStatusCard))
          .totalSpent;

      expect(find.text('Budgets'), findsOneWidget);
      expect(progress().spentAmount.minorUnits, 10000);
      expect(totalSpent(), progress().spentAmount.format());
      final initialProgress = progress();
      final initialCard = card();

      settings.setDark(true);
      await tester.pump();

      expect(card(), same(initialCard));
      expect(progress(), same(initialProgress));

      transactions.add(const TransactionEvent.selected('tx_rent'));
      await tester.pump();
      await tester.pump();

      expect(transactions.state.selectedTransactionId, 'tx_rent');
      expect(card(), isNot(same(initialCard)));
      expect(progress(), same(initialProgress));
      expect(totalSpent(), initialProgress.spentAmount.format());

      transactions.setTransactions([
        rent,
        TransactionEntity(
          id: 'tx_food',
          title: 'Food',
          type: TransactionType.expense,
          amount: Money.fromDecimalString('5.00'),
          accountId: 'acc',
          categoryId: 'cat_housing',
          occurredAt: now.toUtc(),
          createdAt: now.toUtc(),
        ),
      ]);
      await tester.pump();
      await tester.pump();

      expect(transactions.state.allTransactions.map((tx) => tx.id).toList(), [
        'tx_rent',
        'tx_food',
      ]);
      expect(card(), isNot(same(initialCard)));
      expect(progress(), isNot(same(initialProgress)));
      expect(progress().spentAmount.minorUnits, 10500);
      expect(totalSpent(), progress().spentAmount.format());

      budgets.setMonth(2020, 1);
      await tester.pump();
      await tester.pump();

      expect(budgets.state.month, 1);
      expect(progress().spentAmount.minorUnits, 0);
      expect(totalSpent(), progress().spentAmount.format());

      settings.setCurrency('EUR');
      await tester.pump();
      await tester.pump();

      expect(find.byType(CategoryBudgetHighlightCard), findsNothing);
      expect(find.text('No budgets for January 2020'), findsOneWidget);
    },
  );
}
