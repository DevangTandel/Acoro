import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/money.dart';

part 'account.freezed.dart';
part 'account.g.dart';

enum AccountType {
  cash('Cash'),
  bankAccount('Bank account'),
  savings('Savings'),
  investment('Investment'),
  wallet('Wallet'),
  creditCard('Credit Card'),
  loan('Loan'),
  investmentOrWallet('Investment / Wallet');

  const AccountType(this.label);

  final String label;

  bool get isCreditCard => this == AccountType.creditCard;

  bool get isLiabilityType =>
      this == AccountType.creditCard || this == AccountType.loan;
}

@freezed
abstract class Account with _$Account {
  const Account._();

  const factory Account({
    required String id,
    required String name,
    required AccountType type,
    required Money balance,
    Money? creditLimit,
    @Default(0xFF0F766E) int colorValue,
    @Default('account_balance_wallet') String iconKey,
    @Default(true) bool includeInNetWorth,
    @Default(true) bool largeTransactionAlerts,
    @Default(false) bool isArchived,
    required DateTime createdAt,
  }) = _Account;

  factory Account.fromJson(Map<String, dynamic> json) =>
      _$AccountFromJson(json);

  /// True when the account belongs under the "Liabilities" section
  /// (either a Credit Card / Loan type or an account carrying a negative balance).
  bool get isLiability => type.isLiabilityType || balance.isNegative;

  /// For credit cards with a defined credit limit, returns the remaining
  /// available credit (`creditLimit + balance`, where balance becomes negative as money is spent).
  Money? get availableCredit {
    if (!type.isCreditCard || creditLimit == null) return null;
    return creditLimit! + balance;
  }

  /// For credit cards with a positive credit limit, returns the utilization ratio (0.0 to 1.0+).
  double? get creditUtilizationRatio {
    if (!type.isCreditCard ||
        creditLimit == null ||
        creditLimit!.minorUnits <= 0) {
      return null;
    }
    if (balance.minorUnits >= 0) return 0.0;
    return (-balance.minorUnits) / creditLimit!.minorUnits;
  }
}
