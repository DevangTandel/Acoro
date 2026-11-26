import 'package:flutter/foundation.dart' hide Category;
import 'package:intl/intl.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/local_calendar.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';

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

/// Where a Home planned-bill row comes from.
enum PlannedBillKind {
  /// Recurring template with a real next due date.
  recurring,

  /// Credit card / loan with a balance owed (no stored due date).
  liability,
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
    this.kind = PlannedBillKind.liability,
    this.transactionId,
    this.accountId,
  });

  final String title;
  final Money amount;
  final String dueLabel;
  final String iconKey;
  final bool isUrgent;
  final PlannedBillKind kind;

  /// Recurring template id (recurring rows) — used to open it for editing.
  final String? transactionId;

  /// Owning account id (credit/loan rows) — used to open detail / log payment.
  final String? accountId;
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
    this.nextRecurringBill,
    this.otherCurrencyBillCount = 0,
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

  /// Soonest recurring bill that falls *after* the Home window (primary
  /// currency). Lets the empty state say "Next: Rent · Dec 1".
  final PlannedBillItem? nextRecurringBill;

  /// Recurring bills in the Home window that use a non-primary currency (not
  /// listed because v1 never mixes currencies).
  final int otherCurrencyBillCount;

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
    final nowLocal = (referenceDate ?? DateTime.now()).toLocal();
    final (nowYear, nowMonth) = LocalCalendar.yearMonth(nowLocal);
    final categoriesById = {for (final c in categories) c.id: c};

    // 1. Current Liquid Balance (Cash + Bank Accounts) & Total Net Worth
    final primaryCurrency =
        primaryCurrencyCode ??
        (accounts.isNotEmpty
            ? accounts.first.balance.currencyCode
            : CurrencyOption.fallbackCode);
    var liquidMinor = 0;
    var netWorthMinor = 0;
    var investmentMinor = 0;
    var activeAccountCount = 0;
    final plannedBills = <PlannedBillItem>[];
    final liabilityBills = <PlannedBillItem>[];

    // Look back for bills that came due but haven't been posted yet (the app
    // posts recurring copies on launch/resume), and ahead past the Home window
    // so the empty state can name the next bill.
    const homeWindowDays = 7;
    final upcoming = upcomingRecurringBills(
      transactions: transactions,
      nowLocal: nowLocal,
      withinDays: 40,
      overdueWithinDays: 31,
    );
    PlannedBillItem? nextRecurringBill;
    var otherCurrencyBillCount = 0;
    final startOfToday = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    for (final bill in upcoming) {
      final dueLocal = bill.nextOccurredAt.toLocal();
      final dueDay = DateTime(dueLocal.year, dueLocal.month, dueLocal.day);
      final daysUntil = dueDay.difference(startOfToday).inDays;
      if (bill.template.amount.currencyCode != primaryCurrency) {
        if (daysUntil <= homeWindowDays) otherCurrencyBillCount++;
        continue;
      }
      final dateText = DateFormat('MMM d').format(dueLocal);
      final dueLabel = daysUntil < 0
          ? 'Overdue · $dateText'
          : daysUntil == 0
          ? 'Due today'
          : daysUntil == 1
          ? 'Due tomorrow'
          : 'Due $dateText';
      final cat = bill.template.categoryId == null
          ? null
          : categoriesById[bill.template.categoryId];
      final item = PlannedBillItem(
        title: bill.template.title,
        amount: bill.template.amount,
        dueLabel: dueLabel,
        iconKey: cat?.iconKey ?? 'event_repeat',
        isUrgent: daysUntil <= 1,
        kind: PlannedBillKind.recurring,
        transactionId: bill.template.id,
      );
      if (daysUntil > homeWindowDays) {
        nextRecurringBill ??= item;
      } else {
        plannedBills.add(item);
      }
    }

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
          // Archived liabilities are closed out — don't nag about them.
          if (account.balance.isNegative && !account.isArchived) {
            liabilityBills.add(
              PlannedBillItem(
                title: account.type == AccountType.loan
                    ? account.name
                    : '${account.name} Due',
                amount: account.balance.abs(),
                // No due date is stored for cards/loans — say what we know.
                dueLabel: 'Balance owed',
                iconKey: account.type == AccountType.loan
                    ? 'directions_car'
                    : 'credit_card',
                isUrgent: account.type == AccountType.creditCard,
                accountId: account.id,
              ),
            );
          }
      }
    }

    // Recurring bills stay in due-date order; liabilities follow, largest
    // urgent balances first.
    liabilityBills.sort((a, b) {
      if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
      final byAmount = b.amount.minorUnits.compareTo(a.amount.minorUnits);
      if (byAmount != 0) return byAmount;
      return a.title.compareTo(b.title);
    });
    plannedBills.addAll(liabilityBills);

    final liquidBalance = Money(
      minorUnits: liquidMinor,
      currencyCode: primaryCurrency,
    );
    final netWorth = Money(
      minorUnits: netWorthMinor,
      currencyCode: primaryCurrency,
    );
    final investmentTotal = Money(
      minorUnits: investmentMinor,
      currencyCode: primaryCurrency,
    );

    // 2. Monthly Income, Monthly Expenses, Today's Cashflow, Largest Expense
    var monthlyIncomeMinor = 0;
    var monthlyExpensesMinor = 0;
    var todayNetMinor = 0;
    var todayTxCount = 0;

    TransactionEntity? largestExpenseTx;

    for (final tx in transactions) {
      if (tx.amount.currencyCode != primaryCurrency) continue;
      final txLocal = tx.occurredAt.toLocal();

      final isCurrentMonth = LocalCalendar.isInLocalMonth(
        tx.occurredAt,
        nowYear,
        nowMonth,
      );
      final isToday =
          isCurrentMonth &&
          txLocal.year == nowLocal.year &&
          txLocal.month == nowLocal.month &&
          txLocal.day == nowLocal.day;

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

    final monthlyIncome = Money(
      minorUnits: monthlyIncomeMinor,
      currencyCode: primaryCurrency,
    );
    final monthlyExpenses = Money(
      minorUnits: monthlyExpensesMinor,
      currencyCode: primaryCurrency,
    );
    final todayNetCashflow = Money(
      minorUnits: todayNetMinor,
      currencyCode: primaryCurrency,
    );

    // 3. Savings Rate % & Financial Health Score (0..100)
    var savingsRatePercent = 0.0;
    if (monthlyIncome.minorUnits > 0) {
      final netSaved = monthlyIncome.minorUnits - monthlyExpenses.minorUnits;
      savingsRatePercent = ((netSaved / monthlyIncome.minorUnits) * 100).clamp(
        -100.0,
        100.0,
      );
    }

    // Financial health score is not shown in product UI (honesty pass).
    // Kept as 0 so unused consumers cannot surface a fake heuristic.
    const healthScore = 0;

    // 4. 6-bar Mini Spending Trend (normalized); empty when no expense data.
    final trendBars = _computeSixBarTrend(
      transactions: transactions,
      now: nowLocal.toUtc(),
    );

    // 5. Emergency Fund Progress — target is 3× monthly expenses only when
    // expenses exist; otherwise target/saved stay at 0 (no $10k placeholder).
    final targetMinor = monthlyExpenses.minorUnits > 0
        ? (monthlyExpenses.minorUnits * 3).clamp(500000, 5000000)
        : 0;
    final emergencyTarget = Money(
      minorUnits: targetMinor,
      currencyCode: primaryCurrency,
    );
    final emergencySaved = targetMinor > 0 && liquidBalance.isPositive
        ? Money(
            minorUnits: liquidBalance.minorUnits.clamp(
              0,
              emergencyTarget.minorUnits,
            ),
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
      nextRecurringBill: nextRecurringBill,
      otherCurrencyBillCount: otherCurrencyBillCount,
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
      final (txYear, txMonth) = LocalCalendar.yearMonth(tx.occurredAt);
      if (txYear != year) continue;
      currency ??= tx.amount.currencyCode;
      if (tx.amount.currencyCode != currency) continue;
      totals[txMonth - 1] += tx.amount.majorAmount;
    }

    return [
      for (var i = 0; i < 12; i++)
        MonthlySpendBar(month: i + 1, label: labels[i], amountMajor: totals[i]),
    ];
  }

  /// Distinct years present in expense/income txs, newest first.
  static List<int> availableTransactionYears({
    required List<TransactionEntity> transactions,
    DateTime? referenceDate,
  }) {
    final years = <int>{};
    for (final tx in transactions) {
      years.add(LocalCalendar.yearMonth(tx.occurredAt).$1);
    }
    final nowYear = LocalCalendar.yearMonth(referenceDate ?? DateTime.now()).$1;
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
    return [for (final v in buckets) (v / maxVal).clamp(0.0, 1.0)];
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
        final pctLeft = ((1.0 - item.utilizationRatio) * 100).round().clamp(
          0,
          100,
        );
        return (
          '$pctLeft% of your $catName budget remains.',
          '${item.remainingAmount.format(currencyCode: currencyCode)} left this month.',
        );
      }
      if (item.alertLevel.isExceeded) {
        final overage = item.spentAmount - item.budget.limitAmount;
        return (
          '$catName is over budget by ${overage.format(currencyCode: currencyCode)}.',
          'Spent ${item.spentAmount.format(currencyCode: currencyCode)} of '
              '${item.budget.limitAmount.format(currencyCode: currencyCode)}.',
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
