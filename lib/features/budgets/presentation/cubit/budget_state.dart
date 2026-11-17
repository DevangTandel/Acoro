import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/currency_option.dart';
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
    final monthlyExpensesMinorByCategory = <String, int>{};

    for (final tx in allTransactions) {
      if (!tx.type.isExpense || tx.categoryId == null) continue;
      if (tx.occurredAt.year == year && tx.occurredAt.month == month) {
        monthlyExpensesMinorByCategory[tx.categoryId!] =
            (monthlyExpensesMinorByCategory[tx.categoryId!] ?? 0) +
                tx.amount.minorUnits;
      }
    }

    return [
      for (final budget in budgets)
        BudgetProgress(
          budget: budget,
          spentAmount: Money(
            minorUnits: monthlyExpensesMinorByCategory[budget.categoryId] ?? 0,
            currencyCode: budget.limitAmount.currencyCode,
            decimalDigits: budget.limitAmount.decimalDigits,
          ),
        ),
    ];
  }

  Money get totalMonthlyBudgetLimit {
    final currency = budgets.isNotEmpty
        ? budgets.first.limitAmount.currencyCode
        : CurrencyOption.fallbackCode;
    var minorSum = 0;
    for (final b in budgets) {
      minorSum += b.limitAmount.minorUnits;
    }
    return Money(minorUnits: minorSum, currencyCode: currency);
  }

  Money computeTotalBudgetedSpent(List<TransactionEntity> allTransactions) {
    final currency = budgets.isNotEmpty
        ? budgets.first.limitAmount.currencyCode
        : CurrencyOption.fallbackCode;
    var minorSum = 0;
    for (final progress in computeProgress(allTransactions)) {
      minorSum += progress.spentAmount.minorUnits;
    }
    return Money(minorUnits: minorSum, currencyCode: currency);
  }
}
