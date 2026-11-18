import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/database/hive_encryption_key_store.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/data/repositories/hive_account_repository.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/transactions/data/repositories/hive_transaction_repository.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  late Directory tempDir;
  late HiveDatabaseService dbService;
  late HiveAccountRepository accountRepository;
  late HiveTransactionRepository transactionRepository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ispend_step4_tx_test_');
    dbService = HiveDatabaseService(InMemoryHiveEncryptionKeyStore());
    await dbService.init(testPath: tempDir.path);
    accountRepository = HiveAccountRepository(dbService);
    transactionRepository = HiveTransactionRepository(dbService);

    await accountRepository.saveAccount(
      Account(
        id: 'acc_checking',
        name: 'Checking',
        type: AccountType.bankAccount,
        balance: Money.fromDecimalString('1000.00'),
        createdAt: DateTime.utc(2026, 10, 1),
      ),
    );
    await accountRepository.saveAccount(
      Account(
        id: 'acc_savings',
        name: 'Savings',
        type: AccountType.bankAccount,
        balance: Money.fromDecimalString('500.00'),
        createdAt: DateTime.utc(2026, 10, 2),
      ),
    );
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Expense and Income atomically update, edit, and rollback account balance', () async {
    final expense = TransactionEntity(
      id: 'tx_1',
      title: 'Grocery Store',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('150.00'),
      accountId: 'acc_checking',
      categoryId: 'cat_food_dining',
      occurredAt: DateTime.utc(2026, 10, 10),
      createdAt: DateTime.utc(2026, 10, 10),
    );

    final createRes = await transactionRepository.createTransaction(expense);
    expect(createRes.isSuccess, isTrue);

    // $1,000 - $150 = $850
    var checking = (await accountRepository.getAccountById('acc_checking')).dataOrNull!;
    expect(checking.balance.minorUnits, 85000);

    // Edit expense from $150 to $200 -> $1,000 - $200 = $800
    final updatedExpense = expense.copyWith(
      amount: Money.fromDecimalString('200.00'),
    );
    final updateRes = await transactionRepository.updateTransaction(updatedExpense);
    expect(updateRes.isSuccess, isTrue);

    checking = (await accountRepository.getAccountById('acc_checking')).dataOrNull!;
    expect(checking.balance.minorUnits, 80000);

    // Delete expense -> balance restores to $1,000
    final deleteRes = await transactionRepository.deleteTransaction('tx_1');
    expect(deleteRes.isSuccess, isTrue);

    checking = (await accountRepository.getAccountById('acc_checking')).dataOrNull!;
    expect(checking.balance.minorUnits, 100000);
  });

  test('Transfer atomically debits source account and credits destination account, and reverses on delete', () async {
    final transfer = TransactionEntity(
      id: 'tx_transfer_1',
      title: 'Move to Savings',
      type: TransactionType.transfer,
      amount: Money.fromDecimalString('300.00'),
      accountId: 'acc_checking',
      destinationAccountId: 'acc_savings',
      occurredAt: DateTime.utc(2026, 10, 15),
      createdAt: DateTime.utc(2026, 10, 15),
    );

    final res = await transactionRepository.createTransaction(transfer);
    expect(res.isSuccess, isTrue);

    var checking = (await accountRepository.getAccountById('acc_checking')).dataOrNull!;
    var savings = (await accountRepository.getAccountById('acc_savings')).dataOrNull!;
    expect(checking.balance.minorUnits, 70000); // $700.00
    expect(savings.balance.minorUnits, 80000); // $800.00

    // Delete transfer -> reverses both accounts back to $1000 and $500
    await transactionRepository.deleteTransaction('tx_transfer_1');
    checking = (await accountRepository.getAccountById('acc_checking')).dataOrNull!;
    savings = (await accountRepository.getAccountById('acc_savings')).dataOrNull!;
    expect(checking.balance.minorUnits, 100000);
    expect(savings.balance.minorUnits, 50000);
  });

  test(
    'deleting source account after transfer restores destination balance and removes related txs',
    () async {
      final transfer = TransactionEntity(
        id: 'tx_transfer_del_src',
        title: 'Move to Savings',
        type: TransactionType.transfer,
        amount: Money.fromDecimalString('300.00'),
        accountId: 'acc_checking',
        destinationAccountId: 'acc_savings',
        occurredAt: DateTime.utc(2026, 10, 15),
        createdAt: DateTime.utc(2026, 10, 15),
      );
      expect(
        (await transactionRepository.createTransaction(transfer)).isSuccess,
        isTrue,
      );

      final deleteRes = await accountRepository.deleteAccount('acc_checking');
      expect(deleteRes.isSuccess, isTrue);

      final checkingGone =
          await accountRepository.getAccountById('acc_checking');
      expect(checkingGone.isFailure, isTrue);

      final savings =
          (await accountRepository.getAccountById('acc_savings')).dataOrNull!;
      expect(savings.balance.minorUnits, 50000); // back to $500

      final txs = (await transactionRepository.getTransactions()).dataOrNull!;
      expect(txs.any((t) => t.id == 'tx_transfer_del_src'), isFalse);
    },
  );

  test(
    'deleting destination account after transfer restores source balance',
    () async {
      final transfer = TransactionEntity(
        id: 'tx_transfer_del_dest',
        title: 'Move to Savings',
        type: TransactionType.transfer,
        amount: Money.fromDecimalString('200.00'),
        accountId: 'acc_checking',
        destinationAccountId: 'acc_savings',
        occurredAt: DateTime.utc(2026, 10, 16),
        createdAt: DateTime.utc(2026, 10, 16),
      );
      expect(
        (await transactionRepository.createTransaction(transfer)).isSuccess,
        isTrue,
      );

      final deleteRes = await accountRepository.deleteAccount('acc_savings');
      expect(deleteRes.isSuccess, isTrue);

      final checking =
          (await accountRepository.getAccountById('acc_checking')).dataOrNull!;
      expect(checking.balance.minorUnits, 100000); // back to $1000

      final savingsGone =
          await accountRepository.getAccountById('acc_savings');
      expect(savingsGone.isFailure, isTrue);
    },
  );

  test(
    'deleting account with only its own expenses removes txs without touching other accounts',
    () async {
      final expense = TransactionEntity(
        id: 'tx_expense_only',
        title: 'Coffee',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('50.00'),
        accountId: 'acc_checking',
        categoryId: 'cat_food_dining',
        occurredAt: DateTime.utc(2026, 10, 12),
        createdAt: DateTime.utc(2026, 10, 12),
      );
      expect(
        (await transactionRepository.createTransaction(expense)).isSuccess,
        isTrue,
      );

      final savingsBefore =
          (await accountRepository.getAccountById('acc_savings')).dataOrNull!;

      final deleteRes = await accountRepository.deleteAccount('acc_checking');
      expect(deleteRes.isSuccess, isTrue);

      final savingsAfter =
          (await accountRepository.getAccountById('acc_savings')).dataOrNull!;
      expect(savingsAfter.balance.minorUnits, savingsBefore.balance.minorUnits);

      final txs = (await transactionRepository.getTransactions()).dataOrNull!;
      expect(txs.any((t) => t.id == 'tx_expense_only'), isFalse);
    },
  );

  test('rejects transfer when source and destination accounts are identical', () async {
    final invalidTransfer = TransactionEntity(
      id: 'tx_bad_transfer',
      title: 'Self Transfer',
      type: TransactionType.transfer,
      amount: Money.fromDecimalString('50.00'),
      accountId: 'acc_checking',
      destinationAccountId: 'acc_checking',
      occurredAt: DateTime.utc(2026, 10, 15),
      createdAt: DateTime.utc(2026, 10, 15),
    );

    final res = await transactionRepository.createTransaction(invalidTransfer);
    expect(res.isFailure, isTrue);
  });

  test('rejects transfer across different account currencies', () async {
    await accountRepository.saveAccount(
      Account(
        id: 'acc_inr',
        name: 'INR Wallet',
        type: AccountType.wallet,
        balance: Money.fromDecimalString('1000.00', currencyCode: 'INR'),
        createdAt: DateTime.utc(2026, 10, 3),
      ),
    );

    final crossCurrency = TransactionEntity(
      id: 'tx_fx_transfer',
      title: 'USD to INR',
      type: TransactionType.transfer,
      amount: Money.fromDecimalString('50.00'),
      accountId: 'acc_checking',
      destinationAccountId: 'acc_inr',
      occurredAt: DateTime.utc(2026, 10, 15),
      createdAt: DateTime.utc(2026, 10, 15),
    );

    final res = await transactionRepository.createTransaction(crossCurrency);
    expect(res.isFailure, isTrue);
    expect(
      res.failureOrNull?.message,
      contains('same currency'),
    );

    final checking =
        (await accountRepository.getAccountById('acc_checking')).dataOrNull!;
    final inr =
        (await accountRepository.getAccountById('acc_inr')).dataOrNull!;
    expect(checking.balance.minorUnits, 100000);
    expect(inr.balance.minorUnits, 100000);
  });

  test('supports non-USD account currency (EUR) without throwing currency mismatch error', () async {
    await accountRepository.saveAccount(
      Account(
        id: 'acc_eur',
        name: 'Euro Account',
        type: AccountType.bankAccount,
        balance: Money.fromDecimalString('1000.00', currencyCode: 'EUR'),
        createdAt: DateTime.utc(2026, 10, 1),
      ),
    );

    final expense = TransactionEntity(
      id: 'tx_eur_1',
      title: 'Paris Cafe',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('25.00', currencyCode: 'EUR'),
      accountId: 'acc_eur',
      categoryId: 'cat_food_dining',
      occurredAt: DateTime.utc(2026, 10, 16),
      createdAt: DateTime.utc(2026, 10, 16),
    );

    final res = await transactionRepository.createTransaction(expense);
    expect(res.isSuccess, isTrue);

    final updatedEur = (await accountRepository.getAccountById('acc_eur')).dataOrNull!;
    expect(updatedEur.balance.currencyCode, 'EUR');
    expect(updatedEur.balance.minorUnits, 97500);
  });
}
