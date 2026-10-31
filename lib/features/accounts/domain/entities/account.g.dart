// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Account _$AccountFromJson(Map<String, dynamic> json) => _Account(
  id: json['id'] as String,
  name: json['name'] as String,
  type: $enumDecode(_$AccountTypeEnumMap, json['type']),
  balance: Money.fromJson(json['balance'] as Map<String, dynamic>),
  creditLimit: json['creditLimit'] == null
      ? null
      : Money.fromJson(json['creditLimit'] as Map<String, dynamic>),
  colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF0F766E,
  iconKey: json['iconKey'] as String? ?? 'account_balance_wallet',
  includeInNetWorth: json['includeInNetWorth'] as bool? ?? true,
  largeTransactionAlerts: json['largeTransactionAlerts'] as bool? ?? true,
  isArchived: json['isArchived'] as bool? ?? false,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$AccountToJson(_Account instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'type': _$AccountTypeEnumMap[instance.type]!,
  'balance': instance.balance.toJson(),
  'creditLimit': instance.creditLimit?.toJson(),
  'colorValue': instance.colorValue,
  'iconKey': instance.iconKey,
  'includeInNetWorth': instance.includeInNetWorth,
  'largeTransactionAlerts': instance.largeTransactionAlerts,
  'isArchived': instance.isArchived,
  'createdAt': instance.createdAt.toIso8601String(),
};

const _$AccountTypeEnumMap = {
  AccountType.cash: 'cash',
  AccountType.bankAccount: 'bankAccount',
  AccountType.savings: 'savings',
  AccountType.investment: 'investment',
  AccountType.wallet: 'wallet',
  AccountType.creditCard: 'creditCard',
  AccountType.loan: 'loan',
  AccountType.investmentOrWallet: 'investmentOrWallet',
};
