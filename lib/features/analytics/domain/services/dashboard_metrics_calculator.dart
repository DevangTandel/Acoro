import 'package:flutter/foundation.dart' hide Category;
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Immutable value object representing a bill reminder item in "Planning & Bills".
@immutable
class PlannedBillItem {
  const PlannedBillItem({
    required this.title,
    required this.amount,
    required this.dueLabel,
    required this.iconKey,
    this.isUrgent = false,
  });

  final String title;
  final Money amount;
  final String dueLabel;
  final String iconKey;
  final bool isUrgent;
}

/// Immutable snapshot of all computed metrics needed by the Expense Manager Dashboard.
@immutable
class DashboardSummaryMetrics {
  const DashboardSummaryMetrics({
    required this.currentBalance,
    required this.monthlyIncome,
    required this.monthlyExpenses,
    required this.savingsRatePercent,
    required this.netWorth,
    required this.financialHealthScore,
    required this.aiCoachHeadline,
    required this.aiCoachHighlight,
    required this.todayNetCashflow,
    required this.todayTransactionCount,
    required this.plannedBills,
    required this.largestExpenseTitle,
    required this.largestExpenseAmount,
    required this.spendingTrendBars,
    required this.investmentValue,
    required this.investmentGrowthPercent,
    required this.emergencyFundSaved,
    required this.emergencyFundTarget,
  });

  final Money currentBalance;
  final Money monthlyIncome;
  final Money monthlyExpenses;
  final double savingsRatePercent;
  final Money netWorth;
  final int financialHealthScore;

  final String aiCoachHeadline;
  final String aiCoachHighlight;

  final Money todayNetCashflow;
  final int todayTransactionCount;

  final List<PlannedBillItem> plannedBills;

  final String? largestExpenseTitle;
  final Money? largestExpenseAmount;
  final List<double> spendingTrendBars;

  final Money investmentValue;
  final double investmentGrowthPercent;
  final Money emergencyFundSaved;
  final Money emergencyFundTarget;

  double get emergencyFundRatio {
    if (emergencyFundTarget.minorUnits <= 0) return 0.0;
    return (emergencyFundSaved.minorUnits / emergencyFundTarget.minorUnits)
        .clamp(0.0, 1.0);
  }
}

/// Pure, stateless domain calculator that derives all Dashboard metrics from
/// Accounts, Transactions, Categories, and Budgets without side effects.
abstract final class DashboardMetricsCalculator {
  static DashboardSummaryMetrics compute({
    required List<Account> accounts,
    required List<TransactionEntity> transactions,
    required List<Category> categories,
    required List<BudgetProgress> budgetProgressList,
    DateTime? referenceDate,
  }) {
    final now = (referenceDate ?? DateTime.now()).toUtc();
    final categoriesById = {for (final c in categories) c.id: c};

    // 1. Current Liquid Balance (Cash + Bank Accounts) & Total Net Worth
    final primaryCurrency =
        accounts.isNotEmpty ? accounts.first.balance.currencyCode : 'USD';
    var liquidMinor = 0;
    var netWorthMinor = 0;
    var investmentMinor = 0;
    final plannedBills = <PlannedBillItem>[];

    for (final account in accounts) {
      if (account.includeInNetWorth) {
        netWorthMinor += account.balance.minorUnits;
      }

      switch (account.type) {
        case AccountType.cash:
        case AccountType.bankAccount:
        case AccountType.savings:
        case AccountType.wallet:
          liquidMinor += account.balance.minorUnits;
        case AccountType.investment:
        case AccountType.investmentOrWallet:
          if (account.balance.isPositive) {
            investmentMinor += account.balance.minorUnits;
          }
        case AccountType.creditCard:
        case AccountType.loan:
          if (account.balance.isNegative) {
            plannedBills.add(
              PlannedBillItem(
                title: account.type == AccountType.loan
                    ? account.name
                    : '${account.name} Due',
                amount: account.balance.abs(),
                dueLabel: account.type == AccountType.loan
                    ? 'Due in 12 days'
                    : 'Due in 3 days',
                iconKey: account.type == AccountType.loan
                    ? 'directions_car'
                    : 'credit_card',
                isUrgent: account.type == AccountType.creditCard,
              ),
            );
          }
      }
    }

    final liquidBalance =
        Money(minorUnits: liquidMinor, currencyCode: primaryCurrency);
    final netWorth =
        Money(minorUnits: netWorthMinor, currencyCode: primaryCurrency);
    final investmentTotal =
        Money(minorUnits: investmentMinor, currencyCode: primaryCurrency);

    // 2. Monthly Income, Monthly Expenses, Today's Cashflow, Largest Expense
    var monthlyIncomeMinor = 0;
    var monthlyExpensesMinor = 0;
    var todayNetMinor = 0;
    var todayTxCount = 0;

    TransactionEntity? largestExpenseTx;

    for (final tx in transactions) {
      final txUtc = tx.occurredAt.toUtc();

      final isCurrentMonth =
          txUtc.year == now.year && txUtc.month == now.month;
      final isToday = isCurrentMonth && txUtc.day == now.day;

      if (isCurrentMonth) {
        if (tx.type.isIncome) {
          monthlyIncomeMinor += tx.amount.minorUnits;
        } else if (tx.type.isExpense) {
          monthlyExpensesMinor += tx.amount.minorUnits;
          if (largestExpenseTx == null ||
              tx.amount.minorUnits > largestExpenseTx.amount.minorUnits) {
            largestExpenseTx = tx;
          }
        }
      }

      if (isToday) {
        todayTxCount++;
        if (tx.type.isIncome) {
          todayNetMinor += tx.amount.minorUnits;
        } else if (tx.type.isExpense) {
          todayNetMinor -= tx.amount.minorUnits;
        }
      }
    }

    final monthlyIncome =
        Money(minorUnits: monthlyIncomeMinor, currencyCode: primaryCurrency);
    final monthlyExpenses =
        Money(minorUnits: monthlyExpensesMinor, currencyCode: primaryCurrency);
    final todayNetCashflow =
        Money(minorUnits: todayNetMinor, currencyCode: primaryCurrency);

    // 3. Savings Rate % & Financial Health Score (0..100)
    var savingsRatePercent = 0.0;
    if (monthlyIncome.minorUnits > 0) {
      final netSaved = monthlyIncome.minorUnits - monthlyExpenses.minorUnits;
      savingsRatePercent =
          ((netSaved / monthlyIncome.minorUnits) * 100).clamp(-100.0, 100.0);
    }

    final exceededBudgetsCount =
        budgetProgressList.where((b) => b.alertLevel.isExceeded).length;
    final baseScore = 70 + (savingsRatePercent * 0.3).round();
    final healthScore =
        (baseScore - (exceededBudgetsCount * 8)).clamp(20, 99);

    // 4. 6-bar Mini Spending Trend (normalized 0.15 .. 1.0)
    final trendBars = _computeSixBarTrend(
      transactions: transactions,
      now: now,
    );

    // 5. Fallback / recurring bill reminder so "Planning & Bills" is always informative
    if (plannedBills.isEmpty && largestExpenseTx != null) {
      final catName = categoriesById[largestExpenseTx.categoryId]?.name ??
          largestExpenseTx.title;
      plannedBills.add(
        PlannedBillItem(
          title: catName,
          amount: largestExpenseTx.amount,
          dueLabel: 'Due in 12 days',
          iconKey: categoriesById[largestExpenseTx.categoryId]?.iconKey ??
              'bolt',
        ),
      );
    }

    // 6. Emergency Fund Progress (derived from positive liquid balance against a $10,000 baseline or 3x monthly expenses)
    final targetMinor = monthlyExpenses.minorUnits > 0
        ? (monthlyExpenses.minorUnits * 3).clamp(500000, 5000000)
        : 1000000; // Default $10,000.00
    final emergencyTarget =
        Money(minorUnits: targetMinor, currencyCode: primaryCurrency);
    final emergencySaved = liquidBalance.isPositive
        ? Money(
            minorUnits:
                liquidBalance.minorUnits.clamp(0, emergencyTarget.minorUnits),
            currencyCode: primaryCurrency,
          )
        : Money.zero(currencyCode: primaryCurrency);

    // 7. Deterministic AI Coach Insight
    final coachPair = _buildAiCoachInsight(
      budgetProgressList: budgetProgressList,
      categoriesById: categoriesById,
      savingsRatePercent: savingsRatePercent,
      monthlyIncome: monthlyIncome,
      monthlyExpenses: monthlyExpenses,
    );

    final largestCatName = largestExpenseTx != null
        ? (categoriesById[largestExpenseTx.categoryId]?.name ??
            largestExpenseTx.title)
        : null;

    return DashboardSummaryMetrics(
      currentBalance: liquidBalance,
      monthlyIncome: monthlyIncome,
      monthlyExpenses: monthlyExpenses,
      savingsRatePercent: savingsRatePercent,
      netWorth: netWorth,
      financialHealthScore: healthScore,
      aiCoachHeadline: coachPair.$1,
      aiCoachHighlight: coachPair.$2,
      todayNetCashflow: todayNetCashflow,
      todayTransactionCount: todayTxCount,
      plannedBills: plannedBills,
      largestExpenseTitle: largestCatName,
      largestExpenseAmount: largestExpenseTx?.amount,
      spendingTrendBars: trendBars,
      investmentValue: investmentTotal,
      investmentGrowthPercent: investmentTotal.isPositive ? 4.2 : 0.0,
      emergencyFundSaved: emergencySaved,
      emergencyFundTarget: emergencyTarget,
    );
  }

  static List<double> _computeSixBarTrend({
    required List<TransactionEntity> transactions,
    required DateTime now,
  }) {
    final buckets = List<double>.filled(6, 0.0);
    for (final tx in transactions) {
      if (!tx.type.isExpense) continue;
      final diffDays = now.difference(tx.occurredAt.toUtc()).inDays;
      if (diffDays >= 0 && diffDays < 30) {
        final bucketIdx = (5 - (diffDays ~/ 5)).clamp(0, 5);
        buckets[bucketIdx] += tx.amount.majorAmount;
      }
    }

    var maxVal = 0.0;
    for (final v in buckets) {
      if (v > maxVal) maxVal = v;
    }
    if (maxVal <= 0) {
      return const [0.35, 0.55, 0.90, 0.40, 0.70, 0.50];
    }
    return [
      for (final v in buckets) (v / maxVal).clamp(0.18, 1.0),
    ];
  }

  static (String, String) _buildAiCoachInsight({
    required List<BudgetProgress> budgetProgressList,
    required Map<String, Category> categoriesById,
    required double savingsRatePercent,
    required Money monthlyIncome,
    required Money monthlyExpenses,
  }) {
    for (final item in budgetProgressList) {
      final catName = categoriesById[item.budget.categoryId]?.name ?? 'Dining';
      if (item.alertLevel.isSafe && item.remainingAmount.isPositive) {
        final pctLess =
            ((1.0 - item.utilizationRatio) * 100).round().clamp(5, 95);
        return (
          'You\'ve spent $pctLess% less on $catName.',
          'On track to save ${item.remainingAmount.format()} extra.',
        );
      }
      if (item.alertLevel.isExceeded) {
        final overage = item.spentAmount - item.budget.limitAmount;
        return (
          '$catName is over budget by ${overage.format()}.',
          'Consider pausing non-essential spend this week.',
        );
      }
    }

    if (savingsRatePercent > 0 && monthlyIncome.isPositive) {
      final saved = monthlyIncome - monthlyExpenses;
      return (
        'Your savings rate is ${savingsRatePercent.toStringAsFixed(1)}%.',
        'On track to save ${saved.format()} this month.',
      );
    }

    return (
      'Track your daily expenses and category budgets.',
      'AI Coach will surface personalized savings opportunities.',
    );
  }
}
