import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/widgets/transaction_form_dialog.dart';
import 'package:mocktail/mocktail.dart';

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _TestCategoryCubit extends CategoryCubit {
  _TestCategoryCubit(super.repository);

  void setCategories(List<Category> categories) {
    emit(state.copyWith(categories: categories));
  }

  void setSearch(String query) {
    emit(state.copyWith(searchQuery: query));
  }
}

void main() {
  final checking = Account(
    id: 'acc_checking',
    name: 'Main Checking',
    type: AccountType.bankAccount,
    balance: Money.fromDecimalString('5000.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );
  const food = Category(
    id: 'cat_food',
    name: 'Food',
    type: CategoryType.expense,
    iconKey: 'restaurant',
    colorValue: 0xFFFF6B4A,
  );

  testWidgets(
    'a category rename updates the card and leaves the amount field mounted',
    (tester) async {
      final cubit = _TestCategoryCubit(_MockCategoryRepository())
        ..setCategories(const [food]);
      addTearDown(cubit.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<CategoryCubit>.value(
            value: cubit,
            child: TransactionFormScreen(
              accounts: [checking],
              categories: const [food],
              initialType: TransactionType.expense,
              initialAmount: Money.fromDecimalString('12.50'),
            ),
          ),
        ),
      );

      expect(find.text('Food'), findsOneWidget);
      expect(find.text('12.50'), findsOneWidget);
      final amountField = tester.widget(
        find.byKey(const Key('tx_amount_field')),
      );
      final notesField = tester.widget(find.byKey(const Key('tx_note_field')));

      cubit.setCategories(const [
        Category(
          id: 'cat_food',
          name: 'Groceries',
          type: CategoryType.expense,
          iconKey: 'restaurant',
          colorValue: 0xFFFF6B4A,
        ),
      ]);
      await tester.pump();

      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
      expect(
        tester.widget(find.byKey(const Key('tx_amount_field'))),
        same(amountField),
      );
      expect(
        tester.widget(find.byKey(const Key('tx_note_field'))),
        same(notesField),
      );

      cubit.setSearch('rent');
      await tester.pump();

      expect(find.text('Groceries'), findsOneWidget);
      expect(
        tester.widget(find.byKey(const Key('tx_amount_field'))),
        same(amountField),
      );
    },
  );
}
