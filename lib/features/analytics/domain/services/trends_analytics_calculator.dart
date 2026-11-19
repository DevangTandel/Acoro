import 'package:flutter/foundation.dart' hide Category;
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/domain/local_calendar.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Time-range granularity for the Trends & Analytics screen switcher.
enum TrendTimePeriod {
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly');

  const TrendTimePeriod(this.label);

  final String label;
}

/// Single X-axis bucket for `CASH FLOW ANALYSIS` (`Mon..Sun`, `Jan..Jun`, or `2022..2026`).
@immutable
class CashFlowBucketPoint {
  const CashFlowBucketPoint({
    required this.label,
    required this.income,
    required this.expense,
  });

  final String label;
  final Money income;
  final Money expense;
}

/// Ranked category slice for `TOP SPENDING CATEGORIES`.
@immutable
class CategorySpendShare {
  const CategorySpendShare({
    required this.categoryId,
    required this.categoryName,
    required this.amount,
    required this.sharePercent,
    required this.colorValue,
  });

  final String categoryId;
  final String categoryName;
  final Money amount;
  final int sharePercent;
  final int colorValue;
}

/// Transaction item enriched with a trajectory label (`Stabilizing`, `Recurring`, `Spike`)
/// for the `Trend Indicators` list at the bottom of the screen.
@immutable
class TrendIndicatorEntry {
  const TrendIndicatorEntry({
    required this.transaction,
    required this.categoryName,
    required this.iconKey,
    required this.statusLabel,
  });

  final TransactionEntity transaction;
  final String categoryName;
  final String iconKey;
  final String statusLabel;
}

/// Complete immutable snapshot of all metrics required by the `Trends & Analytics` screen.
@immutable
class TrendsAnalyticsSummary {
  const TrendsAnalyticsSummary({
    required this.period,
    required this.cashFlowSeries,
    required this.thisMonthTotalSpend,
    required this.monthOverMonthDeltaPercent,
    required this.monthComparisonProgress,
    required this.budgetUtilizationPercent,
    required this.budgetUtilizationRatio,
    required this.aiCoachVarianceCategory,
    required this.aiCoachVariancePercentText,
    required this.aiCoachRecommendationText,
    required this.topCategoriesTotal,
    required this.topCategoriesCompactLabel,
    required this.topCategories,
    required this.projectedAnnualExtraSavings,
    required this.nextMonthTargetSavings,
    required this.confidenceScorePercent,
    required this.trendIndicators,
  });

  final TrendTimePeriod period;
  final List<CashFlowBucketPoint> cashFlowSeries;

  // Performance Monitor
  final Money thisMonthTotalSpend;
  final double monthOverMonthDeltaPercent;
  final double monthComparisonProgress;
  final int budgetUtilizationPercent;
  final double budgetUtilizationRatio;
  final String aiCoachVarianceCategory;
  final String aiCoachVariancePercentText;
  final String aiCoachRecommendationText;

  // Top Spending Categories
  final Money topCategoriesTotal;
  final String topCategoriesCompactLabel;
  final List<CategorySpendShare> topCategories;

  // AI Projected Saving Plan
  final Money projectedAnnualExtraSavings;
  final Money nextMonthTargetSavings;
  final int confidenceScorePercent;

  // Trend Indicators
  final List<TrendIndicatorEntry> trendIndicators;
}

/// Pure, stateless domain calculator for the `Trends & Analytics` screen.
abstract final class TrendsAnalyticsCalculator {
  static const List<String> _weekDayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _monthShortLabels = [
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

  static TrendsAnalyticsSummary compute({
    required TrendTimePeriod period,
    required List<TransactionEntity> transactions,
    required List<Category> categories,
    required List<BudgetProgress> budgetProgressList,
    DateTime? referenceDate,
    String? primaryCurrencyCode,
  }) {
    final nowLocal = (referenceDate ?? DateTime.now()).toLocal();
    final (nowYear, nowMonth) = LocalCalendar.yearMonth(nowLocal);
    final categoriesById = {for (final c in categories) c.id: c};
    final currency = primaryCurrencyCode ??
        (transactions.isNotEmpty
            ? transactions.first.amount.currencyCode
            : CurrencyOption.fallbackCode);
    Money money(int minorUnits) =>
        Money(minorUnits: minorUnits, currencyCode: currency);

    // 1. Cash Flow Series (Weekly / Monthly / Yearly)
    final cashFlowSeries = switch (period) {
      TrendTimePeriod.weekly =>
        _buildWeeklySeries(transactions, nowLocal.toUtc(), currency),
      TrendTimePeriod.monthly =>
        _buildMonthlySeries(transactions, nowLocal.toUtc(), currency),
      TrendTimePeriod.yearly =>
        _buildYearlySeries(transactions, nowLocal.toUtc(), currency),
    };

    // 2. Performance Monitor: This Month vs Last + Budget Utilization
    var currentMonthExpenseMinor = 0;
    var currentMonthIncomeMinor = 0;
    var prevMonthExpenseMinor = 0;

    final prevMonthLocal = DateTime(nowYear, nowMonth - 1, 1);
    final (prevYear, prevMonth) = LocalCalendar.yearMonth(prevMonthLocal);
    final currentMonthMinorByCategory = <String, int>{};

    for (final tx in transactions) {
      if (tx.amount.currencyCode != currency) continue;

      if (LocalCalendar.isInLocalMonth(tx.occurredAt, nowYear, nowMonth)) {
        if (tx.type.isExpense) {
          currentMonthExpenseMinor += tx.amount.minorUnits;
          if (tx.categoryId != null) {
            currentMonthMinorByCategory[tx.categoryId!] =
                (currentMonthMinorByCategory[tx.categoryId!] ?? 0) +
                    tx.amount.minorUnits;
          }
        } else if (tx.type.isIncome) {
          currentMonthIncomeMinor += tx.amount.minorUnits;
        }
      } else if (LocalCalendar.isInLocalMonth(
            tx.occurredAt,
            prevYear,
            prevMonth,
          ) &&
          tx.type.isExpense) {
        prevMonthExpenseMinor += tx.amount.minorUnits;
      }
    }

    final currentMonthExpense = money(currentMonthExpenseMinor);
    final currentMonthIncome = money(currentMonthIncomeMinor);
    final prevMonthExpense = money(prevMonthExpenseMinor);
    final currentMonthByCategory = {
      for (final e in currentMonthMinorByCategory.entries)
        e.key: money(e.value),
    };

    var momDeltaPercent = 0.0;
    if (prevMonthExpense.minorUnits > 0) {
      momDeltaPercent = ((currentMonthExpense.minorUnits -
                  prevMonthExpense.minorUnits) /
              prevMonthExpense.minorUnits) *
          100.0;
    }

    final monthComparisonProgress = currentMonthIncome.minorUnits > 0
        ? (currentMonthExpense.minorUnits / currentMonthIncome.minorUnits)
            .clamp(0.0, 1.0)
        : 0.0;

    // Budget Utilization
    var totalBudgetLimitMinor = 0;
    var totalBudgetSpentMinor = 0;
    for (final b in budgetProgressList) {
      totalBudgetLimitMinor += b.budget.limitAmount.minorUnits;
      totalBudgetSpentMinor += b.spentAmount.minorUnits;
    }

    final budgetRatio = totalBudgetLimitMinor > 0
        ? (totalBudgetSpentMinor / totalBudgetLimitMinor).clamp(0.0, 1.0)
        : 0.0;
    final budgetPct = (budgetRatio * 100).round();

    // 3. Top Spending Categories (Top 3 + Compact "$4.2k" label)
    final sortedCategoryEntries = currentMonthByCategory.entries.toList()
      ..sort((a, b) => b.value.minorUnits.compareTo(a.value.minorUnits));

    final top3Entries = sortedCategoryEntries.take(3).toList();
    var top3SumMinor = 0;
    for (final e in top3Entries) {
      top3SumMinor += e.value.minorUnits;
    }

    final topCategories = <CategorySpendShare>[];
    for (var i = 0; i < top3Entries.length; i++) {
      final entry = top3Entries[i];
      final cat = categoriesById[entry.key];
      final pct = top3SumMinor > 0
          ? ((entry.value.minorUnits / top3SumMinor) * 100).round()
          : 0;
      topCategories.add(
        CategorySpendShare(
          categoryId: entry.key,
          categoryName: cat?.name ?? 'General',
          amount: entry.value,
          sharePercent: pct,
          colorValue: cat?.colorValue ?? 0xFF0B1C30,
        ),
      );
    }

    final topCategoriesTotal = money(top3SumMinor);
    final compactLabel = formatCompactCurrency(topCategoriesTotal);

    // 4. Variance insight — only when prior-month spend exists (no invented %).
    final String varianceCategory;
    final String variancePctText;
    final String recommendationText;
    if (prevMonthExpense.minorUnits > 0) {
      varianceCategory = 'overall';
      final absPct = momDeltaPercent.abs().toStringAsFixed(0);
      variancePctText =
          momDeltaPercent >= 0 ? '$absPct% higher' : '$absPct% lower';
      recommendationText = 'than last month.';
    } else if (currentMonthExpense.isZero) {
      varianceCategory = 'spending';
      variancePctText = 'unchanged';
      recommendationText = '— no expenses recorded this month.';
    } else {
      varianceCategory = 'spending';
      variancePctText = 'new this month';
      recommendationText = '— no prior month to compare yet.';
    }

    // 5. Projected saving plan — annualize real monthly net only (no fake baselines).
    final monthlyNetSavingsMinor =
        (currentMonthIncome.minorUnits - currentMonthExpense.minorUnits)
            .clamp(0, 999999999);
    final projectedAnnualMinor =
        monthlyNetSavingsMinor > 0 ? monthlyNetSavingsMinor * 12 : 0;
    final nextMonthTargetMinor = monthlyNetSavingsMinor;
    // Confidence score is not shown in product UI (honesty pass).
    const confidenceScore = 0;

    // 6. Trend Indicators (Recent transactions with trajectory status)
    final expenseTxCount =
        transactions.where((t) => t.type.isExpense).length;
    final avgExpenseMinor = expenseTxCount > 0
        ? currentMonthExpense.minorUnits ~/ expenseTxCount
        : 0;

    final trendIndicators = <TrendIndicatorEntry>[
      for (final tx in transactions.take(5))
        TrendIndicatorEntry(
          transaction: tx,
          categoryName: tx.type.isTransfer
              ? 'Transfer'
              : (categoriesById[tx.categoryId]?.name ?? 'General'),
          iconKey: tx.type.isTransfer
              ? 'trending_up'
              : (categoriesById[tx.categoryId]?.iconKey ?? 'category'),
          statusLabel: tx.type.isIncome
              ? 'Income'
              : (tx.amount.minorUnits > avgExpenseMinor * 2
                  ? 'Larger than usual'
                  : 'Typical'),
        ),
    ];

    return TrendsAnalyticsSummary(
      period: period,
      cashFlowSeries: cashFlowSeries,
      thisMonthTotalSpend: currentMonthExpense,
      monthOverMonthDeltaPercent: momDeltaPercent,
      monthComparisonProgress: monthComparisonProgress,
      budgetUtilizationPercent: budgetPct,
      budgetUtilizationRatio: budgetRatio,
      aiCoachVarianceCategory: varianceCategory,
      aiCoachVariancePercentText: variancePctText,
      aiCoachRecommendationText: recommendationText,
      topCategoriesTotal: topCategoriesTotal,
      topCategoriesCompactLabel: compactLabel,
      topCategories: topCategories,
      projectedAnnualExtraSavings: money(projectedAnnualMinor),
      nextMonthTargetSavings: money(nextMonthTargetMinor),
      confidenceScorePercent: confidenceScore,
      trendIndicators: trendIndicators,
    );
  }

  /// Formats a [Money] amount into compact notation such as `₹4.2k` or `$850`.
  static String formatCompactCurrency(Money amount) {
    final major = amount.majorAmount.abs();
    final sign = amount.isNegative ? '-' : '';
    final symbol = CurrencyOption.symbolFor(amount.currencyCode);
    if (major >= 1000) {
      return '$sign$symbol${(major / 1000.0).toStringAsFixed(1)}k';
    }
    return '$sign$symbol${major.toStringAsFixed(0)}';
  }

  static List<CashFlowBucketPoint> _buildWeeklySeries(
    List<TransactionEntity> transactions,
    DateTime now,
    String currencyCode,
  ) {
    final monday = DateTime.utc(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));

    final incomes = List<int>.filled(7, 0);
    final expenses = List<int>.filled(7, 0);

    for (final tx in transactions) {
      if (tx.amount.currencyCode != currencyCode) continue;
      final txDay = DateTime.utc(
        tx.occurredAt.toUtc().year,
        tx.occurredAt.toUtc().month,
        tx.occurredAt.toUtc().day,
      );
      final diff = txDay.difference(monday).inDays;
      if (diff >= 0 && diff < 7) {
        if (tx.type.isIncome) {
          incomes[diff] += tx.amount.minorUnits;
        } else if (tx.type.isExpense) {
          expenses[diff] += tx.amount.minorUnits;
        }
      }
    }

    return [
      for (var i = 0; i < 7; i++)
        CashFlowBucketPoint(
          label: _weekDayLabels[i],
          income: Money(minorUnits: incomes[i], currencyCode: currencyCode),
          expense: Money(minorUnits: expenses[i], currencyCode: currencyCode),
        ),
    ];
  }

  static List<CashFlowBucketPoint> _buildMonthlySeries(
    List<TransactionEntity> transactions,
    DateTime now,
    String currencyCode,
  ) {
    final points = <CashFlowBucketPoint>[];
    for (var offset = 5; offset >= 0; offset--) {
      final mDate = DateTime.utc(now.year, now.month - offset, 1);
      var inc = 0;
      var exp = 0;
      for (final tx in transactions) {
        if (tx.amount.currencyCode != currencyCode) continue;
        final txUtc = tx.occurredAt.toUtc();
        if (txUtc.year == mDate.year && txUtc.month == mDate.month) {
          if (tx.type.isIncome) inc += tx.amount.minorUnits;
          if (tx.type.isExpense) exp += tx.amount.minorUnits;
        }
      }
      points.add(
        CashFlowBucketPoint(
          label: _monthShortLabels[mDate.month - 1],
          income: Money(minorUnits: inc, currencyCode: currencyCode),
          expense: Money(minorUnits: exp, currencyCode: currencyCode),
        ),
      );
    }
    return points;
  }

  static List<CashFlowBucketPoint> _buildYearlySeries(
    List<TransactionEntity> transactions,
    DateTime now,
    String currencyCode,
  ) {
    final points = <CashFlowBucketPoint>[];
    for (var offset = 4; offset >= 0; offset--) {
      final targetYear = now.year - offset;
      var inc = 0;
      var exp = 0;
      for (final tx in transactions) {
        if (tx.amount.currencyCode != currencyCode) continue;
        if (tx.occurredAt.toUtc().year == targetYear) {
          if (tx.type.isIncome) inc += tx.amount.minorUnits;
          if (tx.type.isExpense) exp += tx.amount.minorUnits;
        }
      }
      points.add(
        CashFlowBucketPoint(
          label: '$targetYear',
          income: Money(minorUnits: inc, currencyCode: currencyCode),
          expense: Money(minorUnits: exp, currencyCode: currencyCode),
        ),
      );
    }
    return points;
  }
}
