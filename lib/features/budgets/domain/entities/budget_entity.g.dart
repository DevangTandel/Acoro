// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'budget_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BudgetEntity _$BudgetEntityFromJson(Map<String, dynamic> json) =>
    _BudgetEntity(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String,
      limitAmount: Money.fromJson(json['limitAmount'] as Map<String, dynamic>),
      year: (json['year'] as num).toInt(),
      month: (json['month'] as num).toInt(),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$BudgetEntityToJson(_BudgetEntity instance) =>
    <String, dynamic>{
      'id': instance.id,
      'categoryId': instance.categoryId,
      'limitAmount': instance.limitAmount.toJson(),
      'year': instance.year,
      'month': instance.month,
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
