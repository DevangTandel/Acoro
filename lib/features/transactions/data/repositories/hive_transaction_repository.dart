import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/ledger_write_journal.dart';
import 'package:ispend/features/transactions/domain/services/transaction_balance_ledger.dart';

@LazySingleton(as: TransactionRepository)
class HiveTransactionRepository implements TransactionRepository {
  HiveTransactionRepository(this._dbService)
      : _journal = LedgerWriteJournal(_dbService);

  final HiveDatabaseService _dbService;
  final LedgerWriteJournal _journal;

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    return Stream<List<TransactionEntity>>.multi((controller) {
      controller.add(_readAllSorted());
      final sub = _dbService.transactionsBox.watch().listen(
        (_) => controller.add(_readAllSorted()),
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<Result<List<TransactionEntity>>> getTransactions() async {
    try {
      return Result.success(_readAllSorted());
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to load transactions',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<TransactionEntity>> createTransaction(
    TransactionEntity transaction,
  ) async {
    final validationError = _validateTransaction(transaction);
    if (validationError != null) {
      return Result.failure(validationError);
    }

    try {
      final normalized = transaction.copyWith(title: transaction.title.trim());
      final accountsBefore = _snapshotAffectedAccounts(normalized);
      final accountsMap = <String, Account>{};

      final deltaResult = TransactionBalanceLedger.applyImpact(
        tx: normalized,
        isReversal: false,
        stagedAccounts: accountsMap,
        loadAccount: _loadAccountFromHive,
      );
      if (deltaResult != null) {
        return Result.failure(deltaResult);
      }

      final accountsAfter = {
        for (final entry in accountsMap.entries) entry.key: entry.value.toJson(),
      };
      await _journal.runCreate(
        transactionId: normalized.id,
        accountsBefore: accountsBefore,
        accountsAfter: accountsAfter,
        transactionJson: normalized.toJson(),
      );

      return Result.success(normalized);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to create transaction',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<TransactionEntity>> updateTransaction(
    TransactionEntity updatedTransaction,
  ) async {
    final validationError = _validateTransaction(updatedTransaction);
    if (validationError != null) {
      return Result.failure(validationError);
    }

    try {
      final existingRaw = _dbService.transactionsBox.get(updatedTransaction.id);
      if (existingRaw == null) {
        return const Result.failure(
          AppFailure.notFound(message: 'Transaction to update was not found'),
        );
      }

      final previousTx = TransactionEntity.fromJson(_deepCastMap(existingRaw));
      final normalized =
          updatedTransaction.copyWith(title: updatedTransaction.title.trim());

      final accountsBefore = {
        ..._snapshotAffectedAccounts(previousTx),
        ..._snapshotAffectedAccounts(normalized),
      };
      final stagedAccounts = <String, Account>{};

      final reverseFailure = TransactionBalanceLedger.applyImpact(
        tx: previousTx,
        isReversal: true,
        stagedAccounts: stagedAccounts,
        loadAccount: _loadAccountFromHive,
      );
      if (reverseFailure != null) {
        return Result.failure(reverseFailure);
      }

      final applyFailure = TransactionBalanceLedger.applyImpact(
        tx: normalized,
        isReversal: false,
        stagedAccounts: stagedAccounts,
        loadAccount: _loadAccountFromHive,
      );
      if (applyFailure != null) {
        return Result.failure(applyFailure);
      }

      final accountsAfter = {
        for (final entry in stagedAccounts.entries)
          entry.key: entry.value.toJson(),
      };
      await _journal.runUpdate(
        transactionId: normalized.id,
        accountsBefore: accountsBefore,
        accountsAfter: accountsAfter,
        previousTransactionJson: previousTx.toJson(),
        transactionJson: normalized.toJson(),
      );

      return Result.success(normalized);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to update transaction',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> deleteTransaction(String transactionId) async {
    try {
      final existingRaw = _dbService.transactionsBox.get(transactionId);
      if (existingRaw == null) {
        return const Result.failure(
          AppFailure.notFound(message: 'Transaction not found'),
        );
      }

      final existingTx = TransactionEntity.fromJson(_deepCastMap(existingRaw));
      final accountsBefore = _snapshotAffectedAccounts(existingTx);
      final stagedAccounts = <String, Account>{};

      final reverseFailure = TransactionBalanceLedger.applyImpact(
        tx: existingTx,
        isReversal: true,
        stagedAccounts: stagedAccounts,
        loadAccount: _loadAccountFromHive,
      );
      if (reverseFailure != null) {
        return Result.failure(reverseFailure);
      }

      final accountsAfter = {
        for (final entry in stagedAccounts.entries)
          entry.key: entry.value.toJson(),
      };
      await _journal.runDelete(
        transactionId: transactionId,
        accountsBefore: accountsBefore,
        accountsAfter: accountsAfter,
        previousTransactionJson: existingTx.toJson(),
      );

      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to delete transaction',
          error: e,
        ),
      );
    }
  }

  AppFailure? _validateTransaction(TransactionEntity tx) {
    if (tx.title.trim().isEmpty) {
      return const AppFailure.validation(
        message: 'Transaction title cannot be empty',
        field: 'title',
      );
    }
    if (!tx.amount.isPositive) {
      return const AppFailure.validation(
        message: 'Transaction amount must be greater than zero',
        field: 'amount',
      );
    }
    if (tx.type.isTransfer) {
      if (tx.destinationAccountId == null ||
          tx.destinationAccountId!.trim().isEmpty) {
        return const AppFailure.validation(
          message: 'Destination account is required for transfers',
          field: 'destinationAccountId',
        );
      }
      if (tx.destinationAccountId == tx.accountId) {
        return const AppFailure.validation(
          message: 'Source and destination accounts must be different',
          field: 'destinationAccountId',
        );
      }
      final sourceRaw = _dbService.accountsBox.get(tx.accountId);
      final destRaw = _dbService.accountsBox.get(tx.destinationAccountId);
      if (sourceRaw != null && destRaw != null) {
        final source = Account.fromJson(Map<String, dynamic>.from(sourceRaw));
        final dest = Account.fromJson(Map<String, dynamic>.from(destRaw));
        if (source.balance.currencyCode != dest.balance.currencyCode) {
          return const AppFailure.validation(
            message:
                'Transfers require the same currency on both accounts',
            field: 'destinationAccountId',
          );
        }
      }
    } else {
      if (tx.categoryId == null || tx.categoryId!.trim().isEmpty) {
        return const AppFailure.validation(
          message: 'Category is required for income and expense transactions',
          field: 'categoryId',
        );
      }
    }
    return null;
  }

  Account? _loadAccountFromHive(String accountId) {
    final raw = _dbService.accountsBox.get(accountId);
    if (raw == null) return null;
    return Account.fromJson(_deepCastMap(raw));
  }

  Map<String, Map<String, dynamic>> _snapshotAffectedAccounts(
    TransactionEntity tx,
  ) {
    final ids = <String>{tx.accountId};
    final dest = tx.destinationAccountId;
    if (dest != null && dest.isNotEmpty) ids.add(dest);

    final out = <String, Map<String, dynamic>>{};
    for (final id in ids) {
      final raw = _dbService.accountsBox.get(id);
      if (raw is Map) {
        out[id] = Map<String, dynamic>.from(_deepCastMap(raw));
      }
    }
    return out;
  }

  List<TransactionEntity> _readAllSorted() {
    final list = _dbService.transactionsBox.values
        .map((raw) => TransactionEntity.fromJson(_deepCastMap(raw)))
        .toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return list;
  }

  Map<String, dynamic> _deepCastMap(Map<dynamic, dynamic> raw) {
    return raw.map((key, value) {
      if (value is Map<dynamic, dynamic>) {
        return MapEntry(key.toString(), _deepCastMap(value));
      }
      return MapEntry(key.toString(), value);
    });
  }
}
