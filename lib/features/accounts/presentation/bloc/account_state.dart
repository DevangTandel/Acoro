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
    for (final account in activeAccounts) {
      return account;
    }
    return accounts.first;
  }

  /// Fallback currency from the first account (prefer Settings in UI).
  String get primaryCurrencyCode => accounts.isNotEmpty
      ? accounts.first.balance.currencyCode
      : CurrencyOption.fallbackCode;

  /// True when any active account currency differs from [currencyCode].
  bool hasAccountsOutsideCurrency(String currencyCode) =>
      activeAccounts.any((a) => a.balance.currencyCode != currencyCode);

  List<Account> get activeAccounts =>
      accounts.where((a) => !a.isArchived).toList();

  List<Account> get archivedAccounts =>
      accounts.where((a) => a.isArchived).toList();

  /// Accounts grouped under the "Assets" section (active only).
  List<Account> get assetAccounts =>
      activeAccounts.where((a) => !a.isLiability).toList();

  /// Accounts grouped under the "Liabilities" section (active only).
  List<Account> get liabilityAccounts =>
      activeAccounts.where((a) => a.isLiability).toList();

  /// Net worth using only active accounts in [currencyCode] (no FX mixing).
  Money totalNetWorthIn(String currencyCode) {
    var minorSum = 0;
    for (final account in activeAccounts) {
      if (!account.includeInNetWorth) continue;
      if (account.balance.currencyCode != currencyCode) continue;
      minorSum += account.balance.minorUnits;
    }
    return Money(minorUnits: minorSum, currencyCode: currencyCode);
  }

  Money totalAssetsIn(String currencyCode) {
    var minorSum = 0;
    for (final account in assetAccounts) {
      if (account.balance.currencyCode != currencyCode) continue;
      minorSum += account.balance.minorUnits;
    }
    return Money(minorUnits: minorSum, currencyCode: currencyCode);
  }

  Money totalLiabilitiesIn(String currencyCode) {
    var minorSum = 0;
    for (final account in liabilityAccounts) {
      if (account.balance.currencyCode != currencyCode) continue;
      minorSum += account.balance.minorUnits.abs();
    }
    return Money(minorUnits: minorSum, currencyCode: currencyCode);
  }

  Money signedTotalLiabilitiesIn(String currencyCode) =>
      -totalLiabilitiesIn(currencyCode);

  /// Defaults to first-account currency (tests / callers without Settings).
  Money get totalNetWorth => totalNetWorthIn(primaryCurrencyCode);

  Money get totalAssets => totalAssetsIn(primaryCurrencyCode);

  Money get totalLiabilities => totalLiabilitiesIn(primaryCurrencyCode);

  /// Signed total for the "Liabilities" section header (e.g. `-$10,500.00`).
  Money get signedTotalLiabilities => -totalLiabilities;
}
