import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/local_calendar.dart';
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
  ///
  /// When [primaryCurrencyCode] is set, only budgets and expenses in that
  /// currency are included (same rule as Home aggregates).
  List<BudgetProgress> computeProgress(
    List<TransactionEntity> allTransactions, {
    String? primaryCurrencyCode,
    int? forYear,
    int? forMonth,
  }) {
    final currencyFilter = primaryCurrencyCode;
    final targetYear = forYear ?? year;
    final targetMonth = forMonth ?? month;
    final monthlyExpensesMinorByCategory = <String, int>{};

    for (final tx in allTransactions) {
      if (!tx.type.isExpense || tx.categoryId == null) continue;
      if (currencyFilter != null && tx.amount.currencyCode != currencyFilter) {
        continue;
      }
      if (LocalCalendar.isInLocalMonth(
        tx.occurredAt,
        targetYear,
        targetMonth,
      )) {
        monthlyExpensesMinorByCategory[tx.categoryId!] =
            (monthlyExpensesMinorByCategory[tx.categoryId!] ?? 0) +
            tx.amount.minorUnits;
      }
    }

    // When viewing a different month than the cubit's loaded budgets,
    // still compute spend against those budget rows (Transactions highlight).
    return [
      for (final budget in budgets)
        if (currencyFilter == null ||
            budget.limitAmount.currencyCode == currencyFilter)
          BudgetProgress(
            budget: budget,
            spentAmount: Money(
              minorUnits:
                  monthlyExpensesMinorByCategory[budget.categoryId] ?? 0,
              currencyCode: budget.limitAmount.currencyCode,
              decimalDigits: budget.limitAmount.decimalDigits,
            ),
          ),
    ];
  }

  Money totalMonthlyBudgetLimit({String? primaryCurrencyCode}) {
    final filtered = primaryCurrencyCode == null
        ? budgets
        : budgets
              .where((b) => b.limitAmount.currencyCode == primaryCurrencyCode)
              .toList();
    final currency = filtered.isNotEmpty
        ? filtered.first.limitAmount.currencyCode
        : (primaryCurrencyCode ?? CurrencyOption.fallbackCode);
    var minorSum = 0;
    for (final b in filtered) {
      minorSum += b.limitAmount.minorUnits;
    }
    return Money(minorUnits: minorSum, currencyCode: currency);
  }

  Money totalBudgetedSpent(
    List<BudgetProgress> progressList, {
    String? primaryCurrencyCode,
  }) {
    final currency = progressList.isNotEmpty
        ? progressList.first.spentAmount.currencyCode
        : (primaryCurrencyCode ?? CurrencyOption.fallbackCode);
    var minorSum = 0;
    for (final progress in progressList) {
      minorSum += progress.spentAmount.minorUnits;
    }
    return Money(minorUnits: minorSum, currencyCode: currency);
  }

  Money computeTotalBudgetedSpent(
    List<TransactionEntity> allTransactions, {
    String? primaryCurrencyCode,
  }) {
    return totalBudgetedSpent(
      computeProgress(
        allTransactions,
        primaryCurrencyCode: primaryCurrencyCode,
      ),
      primaryCurrencyCode: primaryCurrencyCode,
    );
  }
}
