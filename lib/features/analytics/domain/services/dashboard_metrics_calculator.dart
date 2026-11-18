import 'package:flutter/foundation.dart' hide Category;
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// One month bucket for the Home monthly spend chart.
@immutable
class MonthlySpendBar {
  const MonthlySpendBar({
    required this.month,
    required this.label,
    required this.amountMajor,
  });

  final int month;
  final String label;
  final double amountMajor;
}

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

/// Immutable snapshot of all computed metrics needed by the ACORO Home dashboard.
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
    required this.activeAccountCount,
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

  /// Non-archived accounts in the primary currency that roll into totals.
  final int activeAccountCount;

  /// Income − expenses for the current calendar month (primary currency).
  Money get monthlyNetCashflow => monthlyIncome - monthlyExpenses;

  bool get hasMonthlyActivity =>
      monthlyIncome.minorUnits != 0 || monthlyExpenses.minorUnits != 0;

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
    String? primaryCurrencyCode,
  }) {
    final now = (referenceDate ?? DateTime.now()).toUtc();
    final categoriesById = {for (final c in categories) c.id: c};

    // 1. Current Liquid Balance (Cash + Bank Accounts) & Total Net Worth
    final primaryCurrency = primaryCurrencyCode ??
        (accounts.isNotEmpty
            ? accounts.first.balance.currencyCode
            : CurrencyOption.fallbackCode);
    var liquidMinor = 0;
    var netWorthMinor = 0;
    var investmentMinor = 0;
    var activeAccountCount = 0;
    final plannedBills = <PlannedBillItem>[];

    for (final account in accounts) {
      // v1: never mix currencies in aggregates (no FX).
      if (account.balance.currencyCode != primaryCurrency) continue;
      if (!account.isArchived) {
        activeAccountCount++;
      }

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
                dueLabel: 'Payment due',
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
      if (tx.amount.currencyCode != primaryCurrency) continue;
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

    // Health score requires current-month activity; otherwise stay at 0
    // (avoid the old misleading base of ~70 with empty / stale data).
    final hasCurrentMonthActivity =
        monthlyIncomeMinor > 0 || monthlyExpensesMinor > 0;
    final int healthScore;
    if (!hasCurrentMonthActivity) {
      healthScore = 0;
    } else {
      final exceededBudgetsCount =
          budgetProgressList.where((b) => b.alertLevel.isExceeded).length;
      final baseScore = 50 + (savingsRatePercent * 0.5).round();
      healthScore = (baseScore - (exceededBudgetsCount * 8)).clamp(0, 100);
    }

    // 4. 6-bar Mini Spending Trend (normalized); empty when no expense data.
    final trendBars = _computeSixBarTrend(
      transactions: transactions,
      now: now,
    );

    // 5. Emergency Fund Progress — target is 3× monthly expenses only when
    // expenses exist; otherwise target/saved stay at 0 (no $10k placeholder).
    final targetMinor = monthlyExpenses.minorUnits > 0
        ? (monthlyExpenses.minorUnits * 3).clamp(500000, 5000000)
        : 0;
    final emergencyTarget =
        Money(minorUnits: targetMinor, currencyCode: primaryCurrency);
    final emergencySaved = targetMinor > 0 && liquidBalance.isPositive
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
      currencyCode: primaryCurrency,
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
      // Growth % needs historical investment snapshots; until then stay at 0.
      investmentGrowthPercent: 0.0,
      emergencyFundSaved: emergencySaved,
      emergencyFundTarget: emergencyTarget,
      activeAccountCount: activeAccountCount,
    );
  }

  /// Expense totals for Jan–Dec of [year] (primary currency only).
  static List<MonthlySpendBar> monthlyExpenseBars({
    required List<TransactionEntity> transactions,
    required int year,
    String? primaryCurrencyCode,
  }) {
    const labels = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final totals = List<double>.filled(12, 0.0);
    String? currency = primaryCurrencyCode;

    for (final tx in transactions) {
      if (!tx.type.isExpense) continue;
      final txUtc = tx.occurredAt.toUtc();
      if (txUtc.year != year) continue;
      currency ??= tx.amount.currencyCode;
      if (tx.amount.currencyCode != currency) continue;
      totals[txUtc.month - 1] += tx.amount.majorAmount;
    }

    return [
      for (var i = 0; i < 12; i++)
        MonthlySpendBar(
          month: i + 1,
          label: labels[i],
          amountMajor: totals[i],
        ),
    ];
  }

  /// Distinct years present in expense/income txs, newest first.
  static List<int> availableTransactionYears({
    required List<TransactionEntity> transactions,
    DateTime? referenceDate,
  }) {
    final years = <int>{};
    for (final tx in transactions) {
      years.add(tx.occurredAt.toUtc().year);
    }
    final nowYear = (referenceDate ?? DateTime.now()).toUtc().year;
    years.add(nowYear);
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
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
      return const [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
    }
    return [
      for (final v in buckets) (v / maxVal).clamp(0.0, 1.0),
    ];
  }

  static (String, String) _buildAiCoachInsight({
    required List<BudgetProgress> budgetProgressList,
    required Map<String, Category> categoriesById,
    required double savingsRatePercent,
    required Money monthlyIncome,
    required Money monthlyExpenses,
    required String currencyCode,
  }) {
    for (final item in budgetProgressList) {
      final catName =
          categoriesById[item.budget.categoryId]?.name ?? 'this category';
      if (item.alertLevel.isSafe && item.remainingAmount.isPositive) {
        final pctLess =
            ((1.0 - item.utilizationRatio) * 100).round().clamp(0, 100);
        return (
          'You\'ve spent $pctLess% less on $catName.',
          'On track to save ${item.remainingAmount.format(currencyCode: currencyCode)} extra.',
        );
      }
      if (item.alertLevel.isExceeded) {
        final overage = item.spentAmount - item.budget.limitAmount;
        return (
          '$catName is over budget by ${overage.format(currencyCode: currencyCode)}.',
          'Consider pausing non-essential spend this week.',
        );
      }
    }

    if (savingsRatePercent > 0 && monthlyIncome.isPositive) {
      final saved = monthlyIncome - monthlyExpenses;
      return (
        'Your savings rate is ${savingsRatePercent.toStringAsFixed(1)}%.',
        'On track to save ${saved.format(currencyCode: currencyCode)} this month.',
      );
    }

    return (
      'Track your daily expenses and category budgets.',
      'Insights appear when you have budgets or savings activity.',
    );
  }
}
