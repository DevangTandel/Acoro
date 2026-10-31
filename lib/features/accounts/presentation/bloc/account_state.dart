import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';

part 'account_state.freezed.dart';

enum AccountStatus { initial, loading, loaded, failure }

@freezed
abstract class AccountState with _$AccountState {
  const AccountState._();

  const factory AccountState({
    @Default(AccountStatus.initial) AccountStatus status,
    @Default(<Account>[]) List<Account> accounts,
    String? selectedAccountId,
    String? errorMessage,
  }) = _AccountState;

  Account? get selectedAccount {
    if (accounts.isEmpty) return null;
    if (selectedAccountId != null) {
      for (final account in accounts) {
        if (account.id == selectedAccountId) return account;
      }
    }
    return accounts.first;
  }

  /// Accounts grouped under the "Assets" section.
  List<Account> get assetAccounts =>
      accounts.where((a) => !a.isLiability).toList();

  /// Accounts grouped under the "Liabilities" section.
  List<Account> get liabilityAccounts =>
      accounts.where((a) => a.isLiability).toList();

  Money get totalNetWorth {
    var sum = Money.zero();
    for (final account in accounts) {
      if (account.includeInNetWorth && account.balance.currencyCode == 'USD') {
        sum = sum + account.balance;
      }
    }
    return sum;
  }

  Money get totalAssets {
    var sum = Money.zero();
    for (final account in assetAccounts) {
      if (account.balance.currencyCode == 'USD') {
        sum = sum + account.balance;
      }
    }
    return sum;
  }

  Money get totalLiabilities {
    var sum = Money.zero();
    for (final account in liabilityAccounts) {
      if (account.balance.currencyCode == 'USD') {
        sum = sum + account.balance.abs();
      }
    }
    return sum;
  }

  /// Signed total for the "Liabilities" section header (e.g. `-$10,500.00`).
  Money get signedTotalLiabilities => -totalLiabilities;
}
