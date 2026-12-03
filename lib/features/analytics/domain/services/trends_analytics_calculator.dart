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
    required this.periodSpend,
    required this.periodRangeLabel,
    required this.spendWindowLabel,
    required this.comparisonTitle,
    required this.comparedWithLabel,
    required this.periodDeltaPercent,
    required this.periodComparisonProgress,
    required this.budgetMonthLabel,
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

  /// Expense total for the selected chip (week, month, or year).
  final Money periodSpend;

  /// Dates that [periodSpend] covers, such as `1–7 Dec 2026`.
  final String periodRangeLabel;

  /// Lowercase window used in sentences: `this week`, `this month`, `this year`.
  final String spendWindowLabel;

  /// Comparison card title, such as `This Week vs Last`.
  final String comparisonTitle;

  /// Uppercase prior-window heading, such as `COMPARED TO LAST WEEK`.
  final String comparedWithLabel;

  /// Expense change versus the previous week, month, or year.
  final double periodDeltaPercent;

  /// Selected-window expense divided by income, clamped to 0–1.
  final double periodComparisonProgress;

  /// Budget month, which does not follow the chip. Example: `December budget`.
  final String budgetMonthLabel;

  // Performance Monitor — calendar month, used by the yearly projection.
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

  static const List<String> _monthFullLabels = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static TrendsAnalyticsSummary compute({
    required TrendTimePeriod period,
    required List<TransactionEntity> transactions,
    required List<Category> categories,
    required List<BudgetProgress> budgetProgressList,
    DateTime? referenceDate,
    String? primaryCurrencyCode,
    int? budgetYear,
    int? budgetMonth,
  }) {
    final nowLocal = (referenceDate ?? DateTime.now()).toLocal();
    final (nowYear, nowMonth) = LocalCalendar.yearMonth(nowLocal);
    final categoriesById = {for (final c in categories) c.id: c};
    final currency =
        primaryCurrencyCode ??
        (transactions.isNotEmpty
            ? transactions.first.amount.currencyCode
            : CurrencyOption.fallbackCode);
    Money money(int minorUnits) =>
        Money(minorUnits: minorUnits, currencyCode: currency);

    // 1. Cash Flow Series (Weekly / Monthly / Yearly)
    final cashFlowSeries = switch (period) {
      TrendTimePeriod.weekly => _buildWeeklySeries(
        transactions,
        nowLocal,
        currency,
      ),
      TrendTimePeriod.monthly => _buildMonthlySeries(
        transactions,
        nowLocal,
        currency,
      ),
      TrendTimePeriod.yearly => _buildYearlySeries(
        transactions,
        nowLocal,
        currency,
      ),
    };

    // 2. Calendar-month totals stay on the local month (projection and budget).
    // The chip window is separate and matches the chart buckets.
    var currentMonthExpenseMinor = 0;
    var currentMonthIncomeMinor = 0;
    var prevMonthExpenseMinor = 0;
    var periodExpenseMinor = 0;
    var periodIncomeMinor = 0;
    var prevPeriodExpenseMinor = 0;

    final prevMonthLocal = DateTime(nowYear, nowMonth - 1, 1);
    final (prevYear, prevMonth) = LocalCalendar.yearMonth(prevMonthLocal);
    final today = _calendarDay(nowLocal);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 7));
    final prevWeekStart = weekStart.subtract(const Duration(days: 7));
    final localYear = today.year;
    final periodMinorByCategory = <String, int>{};

    bool inDays(DateTime instant, DateTime start, DateTime end) {
      final day = _calendarDay(instant);
      return !day.isBefore(start) && day.isBefore(end);
    }

    bool inCurrentPeriod(DateTime instant) {
      return switch (period) {
        TrendTimePeriod.weekly => inDays(instant, weekStart, weekEnd),
        TrendTimePeriod.monthly => LocalCalendar.isInLocalMonth(
          instant,
          nowYear,
          nowMonth,
        ),
        TrendTimePeriod.yearly => instant.toLocal().year == localYear,
      };
    }

    bool inPreviousPeriod(DateTime instant) {
      return switch (period) {
        TrendTimePeriod.weekly => inDays(instant, prevWeekStart, weekStart),
        TrendTimePeriod.monthly => LocalCalendar.isInLocalMonth(
          instant,
          prevYear,
          prevMonth,
        ),
        TrendTimePeriod.yearly => instant.toLocal().year == localYear - 1,
      };
    }

    for (final tx in transactions) {
      if (tx.amount.currencyCode != currency) continue;

      if (LocalCalendar.isInLocalMonth(tx.occurredAt, nowYear, nowMonth)) {
        if (tx.type.isExpense) {
          currentMonthExpenseMinor += tx.amount.minorUnits;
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

      if (inCurrentPeriod(tx.occurredAt)) {
        if (tx.type.isExpense) {
          periodExpenseMinor += tx.amount.minorUnits;
          if (tx.categoryId != null) {
            periodMinorByCategory[tx.categoryId!] =
                (periodMinorByCategory[tx.categoryId!] ?? 0) +
                tx.amount.minorUnits;
          }
        } else if (tx.type.isIncome) {
          periodIncomeMinor += tx.amount.minorUnits;
        }
      } else if (inPreviousPeriod(tx.occurredAt) && tx.type.isExpense) {
        prevPeriodExpenseMinor += tx.amount.minorUnits;
      }
    }

    final currentMonthExpense = money(currentMonthExpenseMinor);
    final currentMonthIncome = money(currentMonthIncomeMinor);
    final prevMonthExpense = money(prevMonthExpenseMinor);
    final periodByCategory = {
      for (final e in periodMinorByCategory.entries) e.key: money(e.value),
    };

    var momDeltaPercent = 0.0;
    if (prevMonthExpense.minorUnits > 0) {
      momDeltaPercent =
          ((currentMonthExpense.minorUnits - prevMonthExpense.minorUnits) /
              prevMonthExpense.minorUnits) *
          100.0;
    }

    final monthComparisonProgress = currentMonthIncome.minorUnits > 0
        ? (currentMonthExpense.minorUnits / currentMonthIncome.minorUnits)
              .clamp(0.0, 1.0)
        : 0.0;

    var periodDeltaPercent = 0.0;
    if (prevPeriodExpenseMinor > 0) {
      periodDeltaPercent =
          ((periodExpenseMinor - prevPeriodExpenseMinor) /
              prevPeriodExpenseMinor) *
          100.0;
    }
    final periodComparisonProgress = periodIncomeMinor > 0
        ? (periodExpenseMinor / periodIncomeMinor).clamp(0.0, 1.0)
        : 0.0;

    final (
      spendWindowLabel,
      comparisonTitle,
      comparedWithLabel,
      previousNoun,
    ) = switch (period) {
      TrendTimePeriod.weekly => (
        'this week',
        'This Week vs Last',
        'COMPARED TO LAST WEEK',
        'week',
      ),
      TrendTimePeriod.monthly => (
        'this month',
        'This Month vs Last',
        'COMPARED TO LAST MONTH',
        'month',
      ),
      TrendTimePeriod.yearly => (
        'this year',
        'This Year vs Last',
        'COMPARED TO LAST YEAR',
        'year',
      ),
    };
    final periodRangeLabel = switch (period) {
      TrendTimePeriod.weekly => _weekRangeLabel(weekStart),
      TrendTimePeriod.monthly => '${_monthFullLabels[nowMonth - 1]} $nowYear',
      TrendTimePeriod.yearly => '$localYear',
    };
    final labelMonth = budgetMonth ?? nowMonth;
    final labelYear = budgetYear ?? nowYear;
    final budgetMonthName = _monthFullLabels[labelMonth - 1];
    final budgetMonthLabel = labelYear == nowYear && labelMonth == nowMonth
        ? '$budgetMonthName budget'
        : '$budgetMonthName $labelYear budget';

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

    // 3. Top Spending Categories for the selected window (Top 3).
    final sortedCategoryEntries = periodByCategory.entries.toList()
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

    // 4. Variance insight for the selected window (no invented %).
    final String varianceCategory;
    final String variancePctText;
    final String recommendationText;
    if (prevPeriodExpenseMinor > 0) {
      varianceCategory = 'overall';
      final absPct = periodDeltaPercent.abs().toStringAsFixed(0);
      variancePctText = periodDeltaPercent >= 0
          ? '$absPct% higher'
          : '$absPct% lower';
      recommendationText = 'than last $previousNoun.';
    } else if (periodExpenseMinor == 0) {
      varianceCategory = 'spending';
      variancePctText = 'unchanged';
      recommendationText = '— no expenses recorded this $previousNoun.';
    } else {
      varianceCategory = 'spending';
      variancePctText = 'new this $previousNoun';
      recommendationText = '— no prior $previousNoun to compare yet.';
    }

    // 5. Projected saving plan — annualize real monthly net only (no fake baselines).
    final monthlyNetSavingsMinor =
        (currentMonthIncome.minorUnits - currentMonthExpense.minorUnits).clamp(
          0,
          999999999,
        );
    final projectedAnnualMinor = monthlyNetSavingsMinor > 0
        ? monthlyNetSavingsMinor * 12
        : 0;
    final nextMonthTargetMinor = monthlyNetSavingsMinor;
    // Confidence score is not shown in product UI (honesty pass).
    const confidenceScore = 0;

    // 6. Trend Indicators (Recent transactions with trajectory status)
    final expenseTxCount = transactions.where((t) => t.type.isExpense).length;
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
      periodSpend: money(periodExpenseMinor),
      periodRangeLabel: periodRangeLabel,
      spendWindowLabel: spendWindowLabel,
      comparisonTitle: comparisonTitle,
      comparedWithLabel: comparedWithLabel,
      periodDeltaPercent: periodDeltaPercent,
      periodComparisonProgress: periodComparisonProgress,
      budgetMonthLabel: budgetMonthLabel,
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

  /// Local calendar day as a UTC date, so week math ignores the clock time.
  static DateTime _calendarDay(DateTime instant) {
    final local = instant.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }

  static String _weekRangeLabel(DateTime monday) {
    final sunday = monday.add(const Duration(days: 6));
    String dayMonth(DateTime day) =>
        '${day.day} ${_monthShortLabels[day.month - 1]}';
    if (monday.year == sunday.year && monday.month == sunday.month) {
      return '${monday.day}–${sunday.day} ${_monthShortLabels[monday.month - 1]} ${monday.year}';
    }
    if (monday.year == sunday.year) {
      return '${dayMonth(monday)} – ${dayMonth(sunday)} ${monday.year}';
    }
    return '${dayMonth(monday)} ${monday.year} – ${dayMonth(sunday)} ${sunday.year}';
  }

  static List<CashFlowBucketPoint> _buildWeeklySeries(
    List<TransactionEntity> transactions,
    DateTime now,
    String currencyCode,
  ) {
    final today = _calendarDay(now);
    final monday = today.subtract(Duration(days: today.weekday - 1));

    final incomes = List<int>.filled(7, 0);
    final expenses = List<int>.filled(7, 0);

    for (final tx in transactions) {
      if (tx.amount.currencyCode != currencyCode) continue;
      final txDay = _calendarDay(tx.occurredAt);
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
    final (year, month) = LocalCalendar.yearMonth(now);
    for (var offset = 5; offset >= 0; offset--) {
      final mDate = DateTime.utc(year, month - offset, 1);
      var inc = 0;
      var exp = 0;
      for (final tx in transactions) {
        if (tx.amount.currencyCode != currencyCode) continue;
        if (LocalCalendar.isInLocalMonth(
          tx.occurredAt,
          mDate.year,
          mDate.month,
        )) {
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
    final year = _calendarDay(now).year;
    for (var offset = 4; offset >= 0; offset--) {
      final targetYear = year - offset;
      var inc = 0;
      var exp = 0;
      for (final tx in transactions) {
        if (tx.amount.currencyCode != currencyCode) continue;
        if (tx.occurredAt.toLocal().year == targetYear) {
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
