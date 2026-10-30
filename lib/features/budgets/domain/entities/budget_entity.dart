import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/money.dart';

part 'budget_entity.freezed.dart';
part 'budget_entity.g.dart';

enum BudgetAlertLevel {
  safe,
  warning,
  exceeded;

  bool get isSafe => this == BudgetAlertLevel.safe;
  bool get isWarning => this == BudgetAlertLevel.warning;
  bool get isExceeded => this == BudgetAlertLevel.exceeded;
}

@freezed
abstract class BudgetEntity with _$BudgetEntity {
  const BudgetEntity._();

  const factory BudgetEntity({
    required String id,
    required String categoryId,
    required Money limitAmount,
    required int year,
    required int month,
    required DateTime updatedAt,
  }) = _BudgetEntity;

  factory BudgetEntity.createId({
    required int year,
    required int month,
    required String categoryId,
    required Money limitAmount,
    DateTime? updatedAt,
  }) {
    return BudgetEntity(
      id: 'budget_${year}_${month}_$categoryId',
      categoryId: categoryId,
      limitAmount: limitAmount,
      year: year,
      month: month,
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
    );
  }

  factory BudgetEntity.fromJson(Map<String, dynamic> json) =>
      _$BudgetEntityFromJson(json);
}

@freezed
abstract class BudgetProgress with _$BudgetProgress {
  const BudgetProgress._();

  const factory BudgetProgress({
    required BudgetEntity budget,
    required Money spentAmount,
  }) = _BudgetProgress;

  Money get remainingAmount => budget.limitAmount - spentAmount;

  double get utilizationRatio {
    if (budget.limitAmount.minorUnits <= 0) return 0.0;
    if (spentAmount.minorUnits <= 0) return 0.0;
    return spentAmount.minorUnits / budget.limitAmount.minorUnits;
  }

  BudgetAlertLevel get alertLevel {
    final ratio = utilizationRatio;
    if (ratio >= 1.0) return BudgetAlertLevel.exceeded;
    if (ratio >= 0.8) return BudgetAlertLevel.warning;
    return BudgetAlertLevel.safe;
  }
}
