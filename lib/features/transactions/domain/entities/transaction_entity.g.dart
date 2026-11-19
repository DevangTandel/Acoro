// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TransactionEntity _$TransactionEntityFromJson(Map<String, dynamic> json) =>
    _TransactionEntity(
      id: json['id'] as String,
      title: json['title'] as String,
      type: $enumDecode(_$TransactionTypeEnumMap, json['type']),
      amount: Money.fromJson(json['amount'] as Map<String, dynamic>),
      accountId: json['accountId'] as String,
      destinationAccountId: json['destinationAccountId'] as String?,
      categoryId: json['categoryId'] as String?,
      note: json['note'] as String?,
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          const <String>[],
      receiptPath: json['receiptPath'] as String?,
      isRecurring: json['isRecurring'] as bool? ?? false,
      recurrenceFrequency: $enumDecodeNullable(
        _$RecurrenceFrequencyEnumMap,
        json['recurrenceFrequency'],
      ),
      recurringOfId: json['recurringOfId'] as String?,
      occurredAt: DateTime.parse(json['occurredAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$TransactionEntityToJson(_TransactionEntity instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'type': _$TransactionTypeEnumMap[instance.type]!,
      'amount': instance.amount.toJson(),
      'accountId': instance.accountId,
      'destinationAccountId': instance.destinationAccountId,
      'categoryId': instance.categoryId,
      'note': instance.note,
      'tags': instance.tags,
      'receiptPath': instance.receiptPath,
      'isRecurring': instance.isRecurring,
      'recurrenceFrequency':
          _$RecurrenceFrequencyEnumMap[instance.recurrenceFrequency],
      'recurringOfId': instance.recurringOfId,
      'occurredAt': instance.occurredAt.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
    };

const _$TransactionTypeEnumMap = {
  TransactionType.expense: 'expense',
  TransactionType.income: 'income',
  TransactionType.transfer: 'transfer',
};

const _$RecurrenceFrequencyEnumMap = {
  RecurrenceFrequency.daily: 'daily',
  RecurrenceFrequency.weekly: 'weekly',
  RecurrenceFrequency.monthly: 'monthly',
};
