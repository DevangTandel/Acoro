// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'money.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Money _$MoneyFromJson(Map<String, dynamic> json) => _Money(
  minorUnits: (json['minorUnits'] as num).toInt(),
  currencyCode: json['currencyCode'] as String? ?? 'USD',
  decimalDigits: (json['decimalDigits'] as num?)?.toInt() ?? 2,
);

Map<String, dynamic> _$MoneyToJson(_Money instance) => <String, dynamic>{
  'minorUnits': instance.minorUnits,
  'currencyCode': instance.currencyCode,
  'decimalDigits': instance.decimalDigits,
};
