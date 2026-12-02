import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:ispend/features/transactions/presentation/pages/transactions_page.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

class _MockAccountRepository extends Mock implements AccountRepository {}

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _MockBudgetRepository extends Mock implements BudgetRepository {}

void main() {
  testWidgets(
    'lazy list shows the month row, and search waits while the income chip does not',
    (tester) async {
      tester.view.physicalSize = const Size(390, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      final grocery = TransactionEntity(
        id: 'tx_grocery',
        title: 'Trader Joes Groceries',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('125.00'),
        accountId: 'acc_1',
        categoryId: 'cat_food',
        occurredAt: DateTime(now.year, now.month, 15, 12),
        createdAt: DateTime(now.year, now.month, 15, 12),
      );
      final repository = _MockTransactionRepository();
      when(
        () => repository.watchTransactions(),
      ).thenAnswer((_) => Stream.value([grocery]));
      when(
        () => repository.getTransactions(),
      ).thenAnswer((_) async => Result.success([grocery]));

      final transactions = TransactionBloc(
        repository,
        RecurringTransactionMaterializer(repository),
        RecurringLocalReminderService(repository),
      );
      addTearDown(transactions.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => AccountBloc(_MockAccountRepository()),
              ),
              BlocProvider(
                create: (_) => CategoryCubit(_MockCategoryRepository()),
              ),
              BlocProvider(create: (_) => BudgetCubit(_MockBudgetRepository())),
              BlocProvider.value(value: transactions),
            ],
            child: const TransactionsPage(),
          ),
        ),
      );
      await tester.pump();
      transactions.add(const TransactionEvent.started());
      await tester.pump();
      await tester.pump();

      expect(
        transactions.state.filteredTransactions.map((tx) => tx.title).toList(),
        ['Trader Joes Groceries'],
      );
      await tester.scrollUntilVisible(
        find.text('Trader Joes Groceries'),
        400,
        scrollable: find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          ),
        ),
      );
      expect(find.text('Trader Joes Groceries'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('tx_search_field')), 'zzzz');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Trader Joes Groceries'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tx_filter_income')));
      await tester.pump();
      expect(find.text('Trader Joes Groceries'), findsNothing);
      expect(find.text('No matches'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
    },
  );
}
