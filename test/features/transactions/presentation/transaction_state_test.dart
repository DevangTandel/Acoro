import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_filter.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_state.dart';

void main() {
  final salary = TransactionEntity(
    id: 'tx_salary',
    title: 'Monthly Salary',
    type: TransactionType.income,
    amount: Money.fromDecimalString('4000.00'),
    accountId: 'acc_1',
    categoryId: 'cat_salary',
    occurredAt: DateTime.utc(2026, 10, 1),
    createdAt: DateTime.utc(2026, 10, 1),
  );
  final groceries = TransactionEntity(
    id: 'tx_groceries',
    title: 'Trader Joes Groceries',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('125.00'),
    accountId: 'acc_1',
    categoryId: 'cat_food',
    occurredAt: DateTime.utc(2026, 10, 5),
    createdAt: DateTime.utc(2026, 10, 5),
  );
  final rent = TransactionEntity(
    id: 'tx_rent',
    title: 'Rent',
    type: TransactionType.expense,
    amount: Money.fromDecimalString('75.00'),
    accountId: 'acc_1',
    categoryId: 'cat_housing',
    occurredAt: DateTime.utc(2026, 10, 2),
    createdAt: DateTime.utc(2026, 10, 2),
  );
  final transfer = TransactionEntity(
    id: 'tx_transfer',
    title: 'Move to Savings',
    type: TransactionType.transfer,
    amount: Money.fromDecimalString('50.00'),
    accountId: 'acc_1',
    destinationAccountId: 'acc_2',
    occurredAt: DateTime.utc(2026, 10, 3),
    createdAt: DateTime.utc(2026, 10, 3),
  );

  TransactionState loadedState() {
    return TransactionState(
      allTransactions: [salary, groceries, rent, transfer],
      selectedTransactionId: transfer.id,
    );
  }

  test('filters once and reuses income, expense, and the visible list', () {
    final state = loadedState();

    final visible = state.filteredTransactions;
    expect(visible.map((tx) => tx.id), [
      salary.id,
      groceries.id,
      rent.id,
      transfer.id,
    ]);
    expect(identical(visible, state.filteredTransactions), isTrue);
    expect(() => visible.add(salary), throwsUnsupportedError);

    expect(state.filteredTotalIncome.minorUnits, 400000);
    expect(state.filteredTotalExpense.minorUnits, 20000);
    expect(state.filteredNetCashflow.minorUnits, 380000);
    expect(state.selectedTransaction?.id, transfer.id);
  });

  test('a new search state filters again and drops a stale selection', () {
    final state = loadedState();
    final first = state.filteredTransactions;

    final searched = state.copyWith(
      filter: const TransactionFilter(searchQuery: 'rent'),
    );

    expect(searched.filteredTransactions.map((tx) => tx.title), ['Rent']);
    expect(identical(searched.filteredTransactions, first), isFalse);
    expect(searched.filteredTotalIncome.minorUnits, 0);
    expect(searched.filteredTotalExpense.minorUnits, 7500);
    expect(searched.filteredNetCashflow.minorUnits, -7500);
    expect(searched.selectedTransaction?.id, rent.id);

    final expensesOnly = state.copyWith(
      filter: const TransactionFilter(type: TransactionType.expense),
    );
    expect(expensesOnly.filteredTransactions.map((tx) => tx.id), [
      groceries.id,
      rent.id,
    ]);
    expect(expensesOnly.selectedTransaction?.id, groceries.id);
  });
}
