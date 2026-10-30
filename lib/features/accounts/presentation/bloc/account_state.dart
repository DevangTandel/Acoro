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
    for (final account in accounts) {
      if (account.balance.isPositive && account.balance.currencyCode == 'USD') {
        sum = sum + account.balance;
      }
    }
    return sum;
  }

  Money get totalLiabilities {
    var sum = Money.zero();
    for (final account in accounts) {
      if (account.balance.isNegative && account.balance.currencyCode == 'USD') {
        sum = sum + account.balance.abs();
      }
    }
    return sum;
  }
}
