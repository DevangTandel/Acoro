import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/widgets/categories_management_sheet.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_local_reminder_service.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';
import 'package:mocktail/mocktail.dart';

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _MockTransactionRepository extends Mock
    implements TransactionRepository {}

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

void main() {
  final rent = TransactionEntity(
    id: 'tx_rent',
    title: 'Rent',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('100.00'),
    accountId: 'acc',
    categoryId: 'cat_rent',
    occurredAt: DateTime.now().toUtc(),
    createdAt: DateTime.now().toUtc(),
  );
  const food = Category(
    id: 'cat_food',
    name: 'Food',
    type: CategoryType.expense,
    iconKey: 'restaurant',
    colorValue: 0xFFFF6B4A,
  );
  const housing = Category(
    id: 'cat_rent',
    name: 'Rent',
    type: CategoryType.expense,
    iconKey: 'home',
    colorValue: 0xFF0F766E,
  );
  const paycheck = Category(
    id: 'cat_pay',
    name: 'Paycheck',
    type: CategoryType.income,
    iconKey: 'payments',
    colorValue: 0xFF166534,
  );

  testWidgets('category search filters names without scanning usage again', (
    tester,
  ) async {
    final categories = _Categories(_MockCategoryRepository())
      ..setCategories(const [food, housing, paycheck]);
    final transactions = _Transactions(_MockTransactionRepository())
      ..setTransactions([rent]);
    addTearDown(categories.close);
    addTearDown(transactions.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<CategoryCubit>.value(value: categories),
            BlocProvider<TransactionBloc>.value(value: transactions),
          ],
          child: const CategoriesPage(),
        ),
      ),
    );

    CategoriesPageState page() =>
        tester.state<CategoriesPageState>(find.byType(CategoriesPage));

    expect(find.text('1 transactions • 100%'), findsOneWidget);
    expect(find.text('0 transactions • 0%'), findsOneWidget);
    expect(page().usageScanCount, 1);

    await tester.enterText(
      find.byKey(const Key('categories_search_field')),
      'ren',
    );
    await tester.pump();

    expect(find.text('Rent'), findsOneWidget);
    expect(find.text('Food'), findsNothing);
    expect(find.text('0 transactions • 0%'), findsNothing);
    expect(find.text('1 transactions • 100%'), findsOneWidget);
    expect(page().usageScanCount, 1);

    await tester.enterText(
      find.byKey(const Key('categories_search_field')),
      '',
    );
    await tester.pump();
    expect(page().usageScanCount, 1);

    await tester.tap(find.byKey(const Key('categories_filter_income')));
    await tester.pump();

    expect(find.text('Paycheck'), findsOneWidget);
    expect(find.text('0 transactions • 0%'), findsOneWidget);
    expect(page().usageScanCount, 2);
  });

  testWidgets(
    'the transaction category picker skips usage scans while typing',
    (tester) async {
      final categories = _Categories(_MockCategoryRepository())
        ..setCategories(const [food, housing]);
      final transactions = _Transactions(_MockTransactionRepository())
        ..setTransactions([rent]);
      addTearDown(categories.close);
      addTearDown(transactions.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<CategoryCubit>.value(value: categories),
              BlocProvider<TransactionBloc>.value(value: transactions),
            ],
            child: const TransactionCategoryPicker(
              categoryType: CategoryType.expense,
              selectedCategoryId: 'cat_rent',
            ),
          ),
        ),
      );

      TransactionCategoryPickerState picker() =>
          tester.state<TransactionCategoryPickerState>(
            find.byType(TransactionCategoryPicker),
          );

      expect(find.text('1 transactions • 100%'), findsOneWidget);
      expect(picker().usageScanCount, 1);

      await tester.enterText(
        find.byKey(const Key('tx_category_search_field')),
        'foo',
      );
      await tester.pump();

      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Rent'), findsNothing);
      expect(find.text('0 transactions • 0%'), findsOneWidget);
      expect(picker().usageScanCount, 1);

      transactions.setTransactions(const []);
      await tester.pump();
      await tester.pump();

      expect(find.text('0 transactions • 0%'), findsOneWidget);
      expect(picker().usageScanCount, 2);
    },
  );
}
