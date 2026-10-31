import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/domain/repositories/account_repository.dart';

@LazySingleton(as: AccountRepository)
class HiveAccountRepository implements AccountRepository {
  HiveAccountRepository(this._dbService);

  final HiveDatabaseService _dbService;

  @override
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) {
    return Stream<List<Account>>.multi((controller) {
      controller.add(_readAccounts(includeArchived: includeArchived));
      final sub = _dbService.accountsBox.watch().listen(
        (_) => controller.add(_readAccounts(includeArchived: includeArchived)),
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<Result<List<Account>>> getAccounts({
    bool includeArchived = false,
  }) async {
    try {
      return Result.success(_readAccounts(includeArchived: includeArchived));
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to load accounts',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<Account>> getAccountById(String accountId) async {
    try {
      final raw = _dbService.accountsBox.get(accountId);
      if (raw == null) {
        return const Result.failure(
          AppFailure.notFound(message: 'Account not found'),
        );
      }
      return Result.success(Account.fromJson(_deepCastMap(raw)));
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to read account',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<Account>> saveAccount(Account account) async {
    final trimmedName = account.name.trim();
    if (trimmedName.isEmpty) {
      return const Result.failure(
        AppFailure.validation(
          message: 'Account name cannot be empty',
          field: 'name',
        ),
      );
    }

    if (account.type.isCreditCard &&
        account.creditLimit != null &&
        account.creditLimit!.isNegative) {
      return const Result.failure(
        AppFailure.validation(
          message: 'Credit limit cannot be negative',
          field: 'creditLimit',
        ),
      );
    }

    try {
      final normalized = account.copyWith(name: trimmedName);
      await _dbService.accountsBox.put(normalized.id, normalized.toJson());
      return Result.success(normalized);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to save account',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<Account>> updateAccountBalance({
    required String accountId,
    required Money newBalance,
  }) async {
    final existingResult = await getAccountById(accountId);
    return existingResult.fold(
      onFailure: Result.failure,
      onSuccess: (existing) async {
        final updated = existing.copyWith(balance: newBalance);
        return saveAccount(updated);
      },
    );
  }

  @override
  Future<Result<void>> archiveAccount(String accountId) async {
    final existingResult = await getAccountById(accountId);
    return existingResult.fold(
      onFailure: Result.failure,
      onSuccess: (existing) async {
        final archived = existing.copyWith(isArchived: true);
        final saveResult = await saveAccount(archived);
        return saveResult.fold(
          onSuccess: (_) => const Result.success(null),
          onFailure: Result.failure,
        );
      },
    );
  }

  @override
  Future<Result<void>> deleteAccount(String accountId) async {
    try {
      if (!_dbService.accountsBox.containsKey(accountId)) {
        return const Result.failure(
          AppFailure.notFound(message: 'Account not found'),
        );
      }

      // Cascade delete all transactions associated with this account
      final txBox = _dbService.transactionsBox;
      final txKeysToDelete = <dynamic>[];
      for (final entry in txBox.toMap().entries) {
        final raw = entry.value;
        final srcId = raw['accountId']?.toString();
        final destId = raw['destinationAccountId']?.toString();
        if (srcId == accountId || destId == accountId) {
          txKeysToDelete.add(entry.key);
        }
      }

      if (txKeysToDelete.isNotEmpty) {
        await txBox.deleteAll(txKeysToDelete);
      }

      await _dbService.accountsBox.delete(accountId);
      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to delete account',
          error: e,
        ),
      );
    }
  }

  List<Account> _readAccounts({required bool includeArchived}) {
    final list = _dbService.accountsBox.values
        .map((raw) => Account.fromJson(_deepCastMap(raw)))
        .where((a) => includeArchived || !a.isArchived)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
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
