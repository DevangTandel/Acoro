import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/services/account_detail_calculator.dart';
import 'package:ispend/features/accounts/presentation/pages/account_detail_page.dart';
import 'package:ispend/features/accounts/presentation/widgets/account_detail_cards.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_event.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _TestCategoryCubit extends CategoryCubit {
  _TestCategoryCubit(super.repository);

  void setCategories(List<Category> categories) {
    emit(state.copyWith(categories: categories));
  }
}

void main() {
  final account = Account(
    id: 'acc_ef',
    name: 'Emergency Fund',
    type: AccountType.savings,
    balance: Money.fromDecimalString('45280.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );
  final tax = TransactionEntity(
    id: 'tx_tax',
    title: 'Property Tax Payment',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('150.00'),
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
    'category edits leave the balance chart mounted and reuse the summary',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = _MockTransactionRepository();
      when(
        () => repository.watchTransactions(),
      ).thenAnswer((_) => Stream.value([tax]));
      when(
        () => repository.getTransactions(),
      ).thenAnswer((_) async => Result.success([tax]));
      final transactions = TransactionBloc(
        repository,
        RecurringTransactionMaterializer(repository),
        RecurringLocalReminderService(repository),
      );
      final categories = _TestCategoryCubit(_MockCategoryRepository())
        ..setCategories(const [housing]);
      addTearDown(transactions.close);
      addTearDown(categories.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider.value(value: transactions),
                BlocProvider<CategoryCubit>.value(value: categories),
              ],
              child: AccountDetailView(account: account),
            ),
          ),
        ),
      );
      await tester.pump();
      transactions.add(const TransactionEvent.started());
      await tester.pump();
      await tester.pump();

      expect(
        transactions.state.allTransactions.map((tx) => tx.title).toList(),
        ['Property Tax Payment'],
        reason: 'status=${transactions.state.status}',
      );
      expect(find.text('Property Tax Payment'), findsOneWidget);
      final chart = tester.widget<AccountBalanceHistoryCard>(
        find.byType(AccountBalanceHistoryCard),
      );
      final points = chart.points;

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

      expect(
        tester.widget(find.byType(AccountBalanceHistoryCard)),
        same(chart),
      );
      expect(find.text('Property Tax Payment'), findsOneWidget);

      transactions.add(const TransactionEvent.selected('tx_tax'));
      await tester.pump();

      expect(
        tester
            .widget<AccountBalanceHistoryCard>(
              find.byType(AccountBalanceHistoryCard),
            )
            .points,
        same(points),
      );

      await tester.tap(find.byKey(const Key('balance_history_range_oneMonth')));
      await tester.pump();

      expect(
        tester
            .widget<AccountBalanceHistoryCard>(
              find.byType(AccountBalanceHistoryCard),
            )
            .selectedRange,
        BalanceHistoryRange.oneMonth,
      );
      expect(
        tester
            .widget<AccountBalanceHistoryCard>(
              find.byType(AccountBalanceHistoryCard),
            )
            .points,
        isNot(same(points)),
      );
    },
  );
}
