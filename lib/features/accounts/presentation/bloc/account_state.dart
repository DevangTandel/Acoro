import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/currency_option.dart';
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

  /// Primary currency derived from the first account (settings fallback elsewhere).
  String get primaryCurrencyCode => accounts.isNotEmpty
      ? accounts.first.balance.currencyCode
      : CurrencyOption.fallbackCode;

  /// Accounts grouped under the "Assets" section.
  List<Account> get assetAccounts =>
      accounts.where((a) => !a.isLiability).toList();

  /// Accounts grouped under the "Liabilities" section.
  List<Account> get liabilityAccounts =>
      accounts.where((a) => a.isLiability).toList();

  Money get totalNetWorth {
    var minorSum = 0;
    for (final account in accounts) {
      if (account.includeInNetWorth) {
        minorSum += account.balance.minorUnits;
      }
    }
    return Money(minorUnits: minorSum, currencyCode: primaryCurrencyCode);
  }

  Money get totalAssets {
    var minorSum = 0;
    for (final account in assetAccounts) {
      minorSum += account.balance.minorUnits;
    }
    return Money(minorUnits: minorSum, currencyCode: primaryCurrencyCode);
  }

  Money get totalLiabilities {
    var minorSum = 0;
    for (final account in liabilityAccounts) {
      minorSum += account.balance.minorUnits.abs();
    }
    return Money(minorUnits: minorSum, currencyCode: primaryCurrencyCode);
  }

  /// Signed total for the "Liabilities" section header (e.g. `-$10,500.00`).
  Money get signedTotalLiabilities => -totalLiabilities;
}
