import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

part 'budget_state.freezed.dart';

enum BudgetStatus { initial, loading, loaded, failure }

@freezed
abstract class BudgetState with _$BudgetState {
  const BudgetState._();

  const factory BudgetState({
    @Default(BudgetStatus.initial) BudgetStatus status,
    required int year,
    required int month,
    @Default(<BudgetEntity>[]) List<BudgetEntity> budgets,
    String? errorMessage,
  }) = _BudgetState;

  /// Computes per-category [BudgetProgress] against the provided transactions.
  List<BudgetProgress> computeProgress(List<TransactionEntity> allTransactions) {
    final monthlyExpensesByCategory = <String, Money>{};

    for (final tx in allTransactions) {
      if (!tx.type.isExpense || tx.categoryId == null) continue;
      if (tx.occurredAt.year == year && tx.occurredAt.month == month) {
        final current =
            monthlyExpensesByCategory[tx.categoryId!] ?? Money.zero();
        if (tx.amount.currencyCode == current.currencyCode) {
          monthlyExpensesByCategory[tx.categoryId!] = current + tx.amount;
        }
      }
    }

    return [
      for (final budget in budgets)
        BudgetProgress(
          budget: budget,
          spentAmount: monthlyExpensesByCategory[budget.categoryId] ??
              Money.zero(
                currencyCode: budget.limitAmount.currencyCode,
                decimalDigits: budget.limitAmount.decimalDigits,
              ),
        ),
    ];
  }

  Money get totalMonthlyBudgetLimit {
    var sum = Money.zero();
    for (final b in budgets) {
      if (b.limitAmount.currencyCode == 'USD') {
        sum = sum + b.limitAmount;
      }
    }
    return sum;
  }

  Money computeTotalBudgetedSpent(List<TransactionEntity> allTransactions) {
    var sum = Money.zero();
    for (final progress in computeProgress(allTransactions)) {
      if (progress.spentAmount.currencyCode == 'USD') {
        sum = sum + progress.spentAmount;
      }
    }
    return sum;
  }
}
