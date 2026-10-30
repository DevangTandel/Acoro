import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';

abstract interface class BudgetRepository {
  Stream<List<BudgetEntity>> watchBudgetsForMonth({
    required int year,
    required int month,
  });

  Future<Result<List<BudgetEntity>>> getBudgetsForMonth({
    required int year,
    required int month,
  });

  Future<Result<BudgetEntity>> saveBudget(BudgetEntity budget);

  Future<Result<void>> deleteBudget(String budgetId);
}
