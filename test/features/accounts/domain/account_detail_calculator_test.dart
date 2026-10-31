import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/services/account_detail_calculator.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  group('Phase 1: AccountDetailCalculator', () {
    final refDate = DateTime.utc(2026, 10, 30);

    final emergencySavings = Account(
      id: 'acc_emergency',
      name: 'Emergency Fund',
      type: AccountType.savings,
      balance: Money.fromDecimalString('45280.00'),
      createdAt: DateTime.utc(2026, 1, 1),
    );

    final transactions = [
      // Incoming transfer of $1,500 into Emergency Fund
      TransactionEntity(
        id: 'tx_1',
        title: 'Transfer from Checking',
        type: TransactionType.transfer,
        amount: Money.fromDecimalString('1500.00'),
        accountId: 'acc_checking',
        destinationAccountId: 'acc_emergency',
        occurredAt: DateTime.utc(2026, 10, 24),
        createdAt: DateTime.utc(2026, 10, 24),
      ),
      // Direct income of $1,000 into Emergency Fund
      TransactionEntity(
        id: 'tx_2',
        title: 'Interest & Deposit',
        type: TransactionType.income,
        amount: Money.fromDecimalString('1000.00'),
        accountId: 'acc_emergency',
        categoryId: 'cat_salary',
        occurredAt: DateTime.utc(2026, 10, 10),
        createdAt: DateTime.utc(2026, 10, 10),
      ),
      // Expense of $150 from Emergency Fund
      TransactionEntity(
        id: 'tx_3',
        title: 'Property Tax Payment',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('150.00'),
        accountId: 'acc_emergency',
        categoryId: 'cat_housing',
        occurredAt: DateTime.utc(2026, 10, 5),
        createdAt: DateTime.utc(2026, 10, 5),
      ),
      // Unrelated transaction on another account
      TransactionEntity(
        id: 'tx_other',
        title: 'Coffee',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('5.00'),
        accountId: 'acc_checking',
        categoryId: 'cat_food',
        occurredAt: DateTime.utc(2026, 10, 25),
        createdAt: DateTime.utc(2026, 10, 25),
      ),
    ];

    test(
      r'computes This Month Money In (+$2,500), Money Out (-$150), Net Change (+$2,350), Balance History points, and filters Recent Activity',
      () {
        final summary = AccountDetailCalculator.compute(
          account: emergencySavings,
          allTransactions: transactions,
          range: BalanceHistoryRange.sixMonths,
          referenceDate: refDate,
        );

        expect(summary.thisMonthMoneyIn.minorUnits, 250000); // $2,500.00
        expect(summary.thisMonthMoneyOut.minorUnits, 15000); // $150.00
        expect(summary.thisMonthNetChange.minorUnits, 235000); // $2,350.00

        expect(summary.availableBalance.minorUnits, 4528000);
        expect(summary.maskedSubtitle, startsWith('Savings • ****'));

        // Only the 3 transactions involving acc_emergency are included
        expect(summary.recentTransactions.length, 3);
        expect(summary.recentTransactions.first.title, 'Transfer from Checking');

        // 7 historical curve points ending at current balance ($45,280.00)
        expect(summary.balanceHistoryPoints.length, 7);
        expect(summary.balanceHistoryPoints.last, 45280.0);
        // Before October's +$2,350 net change, balance was $42,930.00
        expect(summary.balanceHistoryPoints.first, 42930.0);
      },
    );
  });
}
