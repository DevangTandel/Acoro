import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

abstract interface class TransactionRepository {
  Stream<List<TransactionEntity>> watchTransactions();

  Future<Result<List<TransactionEntity>>> getTransactions();

  /// Saves a new transaction AND atomically adjusts the corresponding account balance(s).
  Future<Result<TransactionEntity>> createTransaction(
    TransactionEntity transaction,
  );

  /// Updates an existing transaction AND atomically reverses the old balance impact
  /// before applying the new balance impact.
  Future<Result<TransactionEntity>> updateTransaction(
    TransactionEntity updatedTransaction,
  );

  /// Deletes a transaction AND atomically reverses its impact on account balance(s).
  Future<Result<void>> deleteTransaction(String transactionId);
}
