import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/services/account_balance_adjustment.dart';
import 'package:ispend/features/categories/domain/services/adjustment_categories.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  Account account({required String balance}) {
    return Account(
      id: 'a1',
      name: 'Cash',
      type: AccountType.cash,
      balance: Money.fromDecimalString(balance),
      createdAt: DateTime.utc(2026, 1, 1),
    );
  }

  test('builds income when target is higher', () {
    final tx = AccountBalanceAdjustment.buildTransaction(
      account: account(balance: '100.00'),
      targetBalance: Money.fromDecimalString('150.00'),
      transactionId: 'tx_1',
      occurredAt: DateTime.utc(2026, 11, 1),
      createdAt: DateTime.utc(2026, 11, 1),
    );
    expect(tx, isNotNull);
    expect(tx!.type, TransactionType.income);
    expect(tx.amount.minorUnits, 5000);
    expect(tx.tags, contains('adjustment'));
    expect(tx.categoryId, AdjustmentCategories.incomeId);
  });

  test('builds expense when target is lower', () {
    final tx = AccountBalanceAdjustment.buildTransaction(
      account: account(balance: '100.00'),
      targetBalance: Money.fromDecimalString('40.00'),
      transactionId: 'tx_2',
      occurredAt: DateTime.utc(2026, 11, 1),
      createdAt: DateTime.utc(2026, 11, 1),
    );
    expect(tx!.type, TransactionType.expense);
    expect(tx.amount.minorUnits, 6000);
    expect(tx.categoryId, AdjustmentCategories.expenseId);
  });

  test('returns null when unchanged', () {
    final tx = AccountBalanceAdjustment.buildTransaction(
      account: account(balance: '100.00'),
      targetBalance: Money.fromDecimalString('100.00'),
      transactionId: 'tx_3',
    );
    expect(tx, isNull);
  });
}
