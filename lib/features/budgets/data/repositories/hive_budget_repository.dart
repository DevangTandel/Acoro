import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/domain/repositories/budget_repository.dart';

@LazySingleton(as: BudgetRepository)
class HiveBudgetRepository implements BudgetRepository {
  HiveBudgetRepository(this._dbService);

  final HiveDatabaseService _dbService;

  @override
  Stream<List<BudgetEntity>> watchBudgetsForMonth({
    required int year,
    required int month,
  }) {
    return Stream<List<BudgetEntity>>.multi((controller) {
      controller.add(_readForMonth(year: year, month: month));
      final sub = _dbService.budgetsBox.watch().listen(
        (_) => controller.add(_readForMonth(year: year, month: month)),
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<Result<List<BudgetEntity>>> getBudgetsForMonth({
    required int year,
    required int month,
  }) async {
    try {
      return Result.success(_readForMonth(year: year, month: month));
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to load budgets',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<BudgetEntity>> saveBudget(BudgetEntity budget) async {
    if (!budget.limitAmount.isPositive) {
      return const Result.failure(
        AppFailure.validation(
          message: 'Budget limit must be greater than zero',
          field: 'limitAmount',
        ),
      );
    }
    if (budget.month < 1 || budget.month > 12) {
      return const Result.failure(
        AppFailure.validation(
          message: 'Month must be between 1 and 12',
          field: 'month',
        ),
      );
    }

    try {
      await _dbService.budgetsBox.put(budget.id, budget.toJson());
      return Result.success(budget);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to save budget',
          error: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> deleteBudget(String budgetId) async {
    try {
      if (!_dbService.budgetsBox.containsKey(budgetId)) {
        return const Result.failure(
          AppFailure.notFound(message: 'Budget not found'),
        );
      }
      await _dbService.budgetsBox.delete(budgetId);
      return const Result.success(null);
    } catch (e) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to delete budget',
          error: e,
        ),
      );
    }
  }

  List<BudgetEntity> _readForMonth({required int year, required int month}) {
    final list = _dbService.budgetsBox.values
        .map((raw) => BudgetEntity.fromJson(_deepCastMap(raw)))
        .where((b) => b.year == year && b.month == month)
        .toList()
      ..sort(
        (a, b) =>
            b.limitAmount.minorUnits.compareTo(a.limitAmount.minorUnits),
      );
    return list;
  }

  Map<String, dynamic> _deepCastMap(Map<dynamic, dynamic> raw) {
    return raw.map((key, value) {
      if (value is Map<dynamic, dynamic>) {
        return MapEntry(key.toString(), _deepCastMap(value));
      }
      return MapEntry(key.toString(), value);
    });
  }
}
