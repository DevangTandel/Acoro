import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/database/hive_encryption_key_store.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/transactions/data/repositories/hive_transaction_repository.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/services/ledger_integrity_service.dart';
import 'package:ispend/features/transactions/domain/services/ledger_write_journal.dart';

void main() {
  late Directory tempDir;
  late HiveDatabaseService db;
  late HiveTransactionRepository txRepo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ledger_journal_');
    db = HiveDatabaseService(InMemoryHiveEncryptionKeyStore());
    await db.init(testPath: tempDir.path);
    txRepo = HiveTransactionRepository(db);

    final checking = Account(
      id: 'acc_checking',
      name: 'Checking',
      type: AccountType.bankAccount,
      balance: Money.fromDecimalString('1000.00'),
      createdAt: DateTime.utc(2026, 1, 1),
    );
    await db.accountsBox.put(checking.id, checking.toJson());
  });

  tearDown(() async {
    LedgerWriteJournal.debugThrowAfterAccountsWrite = null;
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'recoverPendingOps rolls back create interrupted after accounts write',
    () async {
      LedgerWriteJournal.debugThrowAfterAccountsWrite = () {
        throw StateError('simulated crash');
      };

      final expense = TransactionEntity(
        id: 'tx_crash',
        title: 'Crash me',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('50.00'),
        accountId: 'acc_checking',
        categoryId: 'cat_food',
        occurredAt: DateTime.utc(2026, 11, 1),
        createdAt: DateTime.utc(2026, 11, 1),
      );

      final result = await txRepo.createTransaction(expense);
      expect(result.isFailure, isTrue);

      // Accounts were written to 950 before crash; tx may be missing.
      expect(_balanceMinor(db, 'acc_checking'), 95000);
      expect(db.ledgerPendingBox.isNotEmpty, isTrue);

      final recovered = await LedgerWriteJournal(db).recoverPendingOps();
      expect(recovered, isTrue);
      expect(db.ledgerPendingBox.isEmpty, isTrue);
      expect(db.transactionsBox.get('tx_crash'), isNull);
      expect(_balanceMinor(db, 'acc_checking'), 100000);
    },
  );

  test('successful create clears pending journal', () async {
    final expense = TransactionEntity(
      id: 'tx_ok',
      title: 'Coffee',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('5.00'),
      accountId: 'acc_checking',
      categoryId: 'cat_food',
      occurredAt: DateTime.utc(2026, 11, 1),
      createdAt: DateTime.utc(2026, 11, 1),
    );
    final result = await txRepo.createTransaction(expense);
    expect(result.isSuccess, isTrue);
    expect(db.ledgerPendingBox.isEmpty, isTrue);
    expect(_balanceMinor(db, 'acc_checking'), 99500);
  });

  test('integrity check flags orphan transaction', () async {
    await db.transactionsBox.put('tx_orphan', {
      'id': 'tx_orphan',
      'title': 'Ghost',
      'type': 'expense',
      'amount': {'minorUnits': 100, 'currencyCode': 'USD', 'decimalDigits': 2},
      'accountId': 'missing_acc',
      'categoryId': 'cat_food',
      'occurredAt': DateTime.utc(2026, 11, 1).toIso8601String(),
      'createdAt': DateTime.utc(2026, 11, 1).toIso8601String(),
    });

    final issues = LedgerIntegrityService(db).check();
    expect(issues.any((i) => i.code == 'orphan_transaction'), isTrue);
  });
}

int? _balanceMinor(HiveDatabaseService db, String accountId) {
  final account = db.accountsBox.get(accountId);
  if (account == null) return null;
  final balance = account['balance'];
  if (balance is! Map) return null;
  final minorUnits = balance['minorUnits'];
  return minorUnits is int ? minorUnits : null;
}
