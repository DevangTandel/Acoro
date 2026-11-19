import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';

abstract interface class AccountRepository {
  Stream<List<Account>> watchAccounts({bool includeArchived = false});

  Future<Result<List<Account>>> getAccounts({bool includeArchived = false});

  Future<Result<Account>> getAccountById(String accountId);

  Future<Result<Account>> saveAccount(Account account);

  Future<Result<Account>> updateAccountBalance({
    required String accountId,
    required Money newBalance,
  });

  Future<Result<void>> archiveAccount(String accountId);

  Future<Result<void>> unarchiveAccount(String accountId);

  /// Permanently deletes the account and removes all transactions associated with it.
  Future<Result<void>> deleteAccount(String accountId);
}
