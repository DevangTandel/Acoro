import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/analytics/presentation/widgets/recent_transactions_card.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

const _dining = Category(
  id: 'cat_food',
  name: 'Dining',
  type: CategoryType.expense,
  iconKey: 'restaurant',
  colorValue: 0xFF006C49,
);

TransactionEntity _tx({
  required String id,
  required String title,
  required TransactionType type,
  required String amount,
  String? categoryId,
  String accountId = 'acc_checking',
}) {
  return TransactionEntity(
    id: id,
    title: title,
    type: type,
    amount: Money.fromDecimalString(amount),
    accountId: accountId,
    categoryId: categoryId,
    occurredAt: DateTime.utc(2026, 10, 22, 12),
    createdAt: DateTime.utc(2026, 10, 22, 12),
  );
}

void main() {
  testWidgets('an empty ledger says nothing is recorded yet', (tester) async {
    var seen = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: RecentTransactionsCard(
            transactions: const [],
            categoriesById: const {},
            onSeeHistoryTap: () => seen = true,
          ),
        ),
      ),
    );

    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('No transactions recorded yet.'), findsOneWidget);
    await tester.tap(find.text('See All'));
    expect(seen, isTrue);
  });

  testWidgets('rows keep signs, cap at five, and fall back to General', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final checking = Account(
      id: 'acc_checking',
      name: 'Checking',
      type: AccountType.bankAccount,
      balance: Money.fromDecimalString('10.00'),
      createdAt: DateTime.utc(2026, 1, 1, 12),
    );
    final rows = [
      _tx(
        id: 'expense',
        title: 'Lunch',
        type: TransactionType.expense,
        amount: '10.00',
        categoryId: 'cat_food',
      ),
      _tx(
        id: 'income',
        title: 'Pay',
        type: TransactionType.income,
        amount: '4.00',
        categoryId: 'cat_salary',
        accountId: 'missing',
      ),
      _tx(
        id: 'move',
        title: 'Move to savings',
        type: TransactionType.transfer,
        amount: '50.00',
      ),
      _tx(
        id: 'zero',
        title: 'Zero snack',
        type: TransactionType.expense,
        amount: '0.00',
        accountId: 'missing',
      ),
      _tx(
        id: 'refund',
        title: 'Refund',
        type: TransactionType.expense,
        amount: '-20.00',
        accountId: 'missing',
      ),
      _tx(
        id: 'sixth',
        title: 'Sixth',
        type: TransactionType.expense,
        amount: '9.00',
        accountId: 'missing',
      ),
    ];
    TransactionEntity? tapped;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecentTransactionsCard(
              transactions: rows,
              categoriesById: const {'cat_food': _dining},
              accountsById: {'acc_checking': checking},
              onTransactionTap: (tx) => tapped = tx,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Checking'), findsOneWidget);
    expect(find.text('Dining'), findsNothing);
    expect(find.text(r'-$10.00'), findsOneWidget);
    expect(find.text(r'+$4.00'), findsOneWidget);
    expect(find.text('Move to savings'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text('⇄ \$50.00'), findsOneWidget);
    expect(find.text('Zero snack'), findsOneWidget);
    expect(find.text(r'-$0.00'), findsOneWidget);
    expect(find.text('General'), findsWidgets);
    expect(find.text('22 Oct'), findsWidgets);
    expect(find.text('Refund'), findsOneWidget);
    expect(find.text(r'--$20.00'), findsOneWidget);
    expect(find.text('Sixth'), findsNothing);

    await tester.tap(find.text('Lunch'));
    expect(tapped?.id, 'expense');
  });
}
