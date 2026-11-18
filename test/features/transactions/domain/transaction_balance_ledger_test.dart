import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/services/transaction_balance_ledger.dart';

void main() {
  final checking = Account(
    id: 'acc_checking',
    name: 'Checking',
    type: AccountType.bankAccount,
    balance: Money.fromDecimalString('1000.00'),
    createdAt: DateTime.utc(2026, 1, 1),
  );
  final savings = Account(
    id: 'acc_savings',
    name: 'Savings',
    type: AccountType.bankAccount,
    balance: Money.fromDecimalString('500.00'),
    createdAt: DateTime.utc(2026, 1, 2),
  );

  final store = <String, Account>{
    checking.id: checking,
    savings.id: savings,
  };

  test('apply then reverse transfer restores both balances', () {
    final staged = <String, Account>{};
    Account? load(String id) => store[id];

    final transfer = TransactionEntity(
      id: 'tx_1',
      title: 'Move',
      type: TransactionType.transfer,
      amount: Money.fromDecimalString('300.00'),
      accountId: checking.id,
      destinationAccountId: savings.id,
      occurredAt: DateTime.utc(2026, 10, 1),
      createdAt: DateTime.utc(2026, 10, 1),
    );

    expect(
      TransactionBalanceLedger.applyImpact(
        tx: transfer,
        isReversal: false,
        stagedAccounts: staged,
        loadAccount: load,
      ),
      isNull,
    );
    expect(staged[checking.id]!.balance.minorUnits, 70000);
    expect(staged[savings.id]!.balance.minorUnits, 80000);

    expect(
      TransactionBalanceLedger.applyImpact(
        tx: transfer,
        isReversal: true,
        stagedAccounts: staged,
        loadAccount: load,
      ),
      isNull,
    );
    expect(staged[checking.id]!.balance.minorUnits, 100000);
    expect(staged[savings.id]!.balance.minorUnits, 50000);
  });
}
