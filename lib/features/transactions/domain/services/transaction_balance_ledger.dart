import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Pure ledger helper: applies or reverses a transaction's balance impact
/// into an in-memory [stagedAccounts] map.
///
/// Used by transaction create/update/delete and by account cascade-delete so
/// counterpart accounts stay consistent when txs are removed.
abstract final class TransactionBalanceLedger {
  /// Loads [accountId] from [stagedAccounts], or via [loadAccount] on miss.
  /// Caches the loaded account into [stagedAccounts].
  static Account? resolveAccount({
    required String accountId,
    required Map<String, Account> stagedAccounts,
    required Account? Function(String id) loadAccount,
  }) {
    final cached = stagedAccounts[accountId];
    if (cached != null) return cached;
    final loaded = loadAccount(accountId);
    if (loaded != null) {
      stagedAccounts[accountId] = loaded;
    }
    return loaded;
  }

  /// Applies (or reverses) [tx] into [stagedAccounts].
  static AppFailure? applyImpact({
    required TransactionEntity tx,
    required bool isReversal,
    required Map<String, Account> stagedAccounts,
    required Account? Function(String id) loadAccount,
  }) {
    final sourceAccount = resolveAccount(
      accountId: tx.accountId,
      stagedAccounts: stagedAccounts,
      loadAccount: loadAccount,
    );
    if (sourceAccount == null) {
      return const AppFailure.notFound(message: 'Source account not found');
    }

    final signedAmount = isReversal ? -tx.amount : tx.amount;
    final alignedSourceDelta = Money(
      minorUnits: signedAmount.minorUnits,
      currencyCode: sourceAccount.balance.currencyCode,
      decimalDigits: sourceAccount.balance.decimalDigits,
    );

    switch (tx.type) {
      case TransactionType.expense:
        stagedAccounts[sourceAccount.id] = sourceAccount.copyWith(
          balance: sourceAccount.balance - alignedSourceDelta,
        );
        return null;

      case TransactionType.income:
        stagedAccounts[sourceAccount.id] = sourceAccount.copyWith(
          balance: sourceAccount.balance + alignedSourceDelta,
        );
        return null;

      case TransactionType.transfer:
        final destId = tx.destinationAccountId;
        if (destId == null) {
          return const AppFailure.validation(
            message: 'Transfer is missing destination account',
            field: 'destinationAccountId',
          );
        }
        final destAccount = resolveAccount(
          accountId: destId,
          stagedAccounts: stagedAccounts,
          loadAccount: loadAccount,
        );
        if (destAccount == null) {
          return const AppFailure.notFound(
            message: 'Destination account not found',
          );
        }
        if (sourceAccount.balance.currencyCode !=
            destAccount.balance.currencyCode) {
          return const AppFailure.validation(
            message:
                'Transfers require the same currency on both accounts',
            field: 'destinationAccountId',
          );
        }

        // Re-read from map in case resolve cached them; apply deltas.
        final sourceNow = stagedAccounts[sourceAccount.id]!;
        final destNow = stagedAccounts[destAccount.id]!;
        stagedAccounts[sourceNow.id] = sourceNow.copyWith(
          balance: sourceNow.balance - alignedSourceDelta,
        );
        stagedAccounts[destNow.id] = destNow.copyWith(
          balance: destNow.balance + alignedSourceDelta,
        );
        return null;
    }
  }
}
