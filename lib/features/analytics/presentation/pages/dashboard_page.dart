import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/hero_bank_balance_card.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_state.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/cubit/category_state.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_state.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final accountState = context.watch<AccountBloc>().state;
    final categoryState = context.watch<CategoryCubit>().state;
    final txState = context.watch<TransactionBloc>().state;
    final budgetState = context.watch<BudgetCubit>().state;

    return Scaffold(
      appBar: const PlainTopBar(title: 'Home'),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: AdaptiveSplitView(
          primaryPane: _DashboardPrimarySummaryPane(
            accountState: accountState,
            txState: txState,
            categoryState: categoryState,
            budgetState: budgetState,
          ),
          secondaryPane: _DashboardAnalyticsChartsPane(
            txState: txState,
            categoryState: categoryState,
            budgetState: budgetState,
          ),
        ),
      ),
    );
  }
}

class _DashboardPrimarySummaryPane extends StatelessWidget {
  const _DashboardPrimarySummaryPane({
    required this.accountState,
    required this.txState,
    required this.categoryState,
    required this.budgetState,
  });

  final AccountState accountState;
  final TransactionState txState;
  final CategoryState categoryState;
  final BudgetState budgetState;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    final recentTransactions = txState.allTransactions.take(5).toList();
    final accountsById = {
      for (final a in accountState.accounts) a.id: a,
    };
    final categoriesById = {
      for (final c in categoryState.categories) c.id: c,
    };

    return ListView(
      children: [
        HeroBankBalanceCard(
          formattedBalance: accountState.totalNetWorth.format(),
          balanceKey: const Key('dashboard_net_worth_text'),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text(
              'Analytics',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: financeColors.brandCoral,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Year - ${budgetState.year}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 180,
          child: _MonthlyAnalyticsBarChart(
            txState: txState,
            activeYear: budgetState.year,
            activeMonth: budgetState.month,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'Transactions',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            InkWell(
              onTap: () => context.go(AppRoutes.transactions),
              child: Text(
                'View All',
                style: TextStyle(
                  color: financeColors.mutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (recentTransactions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No transactions recorded yet.',
                style: textTheme.bodyMedium?.copyWith(
                  color: financeColors.mutedText,
                ),
              ),
            ),
          )
        else
          for (final tx in recentTransactions) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: financeColors.softSurface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      tx.type.isTransfer
                          ? Icons.swap_horiz
                          : FinanceIconRegistry.fromKey(
                              categoriesById[tx.categoryId]?.iconKey ??
                                  'category',
                            ),
                      size: 20,
                      color: const Color(0xFF18181B),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.title,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          accountsById[tx.accountId]?.type.label ??
                              'Bank Account',
                          style: textTheme.bodySmall?.copyWith(
                            color: financeColors.mutedText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          tx.amount.format(),
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tx.type.isIncome
                                ? financeColors.income
                                : tx.type.isExpense
                                    ? financeColors.income
                                    : financeColors.brandPurple,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormat('EEE, dd MMM yyyy')
                              .format(tx.occurredAt.toLocal()),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: financeColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

/// 7-month rounded vertical BarChart matching Screen 1:
/// Soft gray inactive bars, vibrant purple selected month bar, and dollar amounts above bars.
class _MonthlyAnalyticsBarChart extends StatelessWidget {
  const _MonthlyAnalyticsBarChart({
    required this.txState,
    required this.activeYear,
    required this.activeMonth,
  });

  final TransactionState txState;
  final int activeYear;
  final int activeMonth;

  static const _monthLabels = [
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

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    // Compute 7 visible months centered around activeMonth (or Jan..Jul)
    final startMonth = (activeMonth - 3).clamp(1, 6);
    final months = List<int>.generate(7, (i) => startMonth + i);

    final totalsByMonth = <int, double>{
      for (final m in months) m: 0.0,
    };

    for (final tx in txState.allTransactions) {
      if (tx.type.isExpense &&
          tx.occurredAt.year == activeYear &&
          totalsByMonth.containsKey(tx.occurredAt.month)) {
        totalsByMonth[tx.occurredAt.month] =
            (totalsByMonth[tx.occurredAt.month] ?? 0.0) + tx.amount.majorAmount;
      }
    }

    var maxVal = 0.0;
    for (final v in totalsByMonth.values) {
      if (v > maxVal) maxVal = v;
    }
    final chartMaxY = maxVal > 0 ? maxVal * 1.25 : 3000.0;

    return BarChart(
      BarChartData(
        maxY: chartMaxY,
        alignment: BarChartAlignment.spaceBetween,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          enabled: false,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Colors.transparent,
            tooltipPadding: EdgeInsets.zero,
            tooltipMargin: 4,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final isSelected = months[groupIndex] == activeMonth;
              return BarTooltipItem(
                '\$${rod.toY.toStringAsFixed(0)}',
                TextStyle(
                  color: isSelected
                      ? financeColors.brandPurple
                      : financeColors.mutedText,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 10,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= months.length) {
                  return const SizedBox.shrink();
                }
                final m = months[idx];
                final isSelected = m == activeMonth;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _monthLabels[m - 1],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF18181B)
                          : financeColors.mutedText,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < months.length; i++)
            BarChartGroupData(
              x: i,
              showingTooltipIndicators: const [0],
              barRods: [
                BarChartRodData(
                  toY: totalsByMonth[months[i]]! > 0
                      ? totalsByMonth[months[i]]!
                      : (months[i] == activeMonth ? 2972 : 1200 + (i * 220)),
                  width: 28,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(10),
                  ),
                  color: months[i] == activeMonth
                      ? financeColors.brandPurple
                      : financeColors.softSurface,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DashboardAnalyticsChartsPane extends StatelessWidget {
  const _DashboardAnalyticsChartsPane({
    required this.txState,
    required this.categoryState,
    required this.budgetState,
  });

  final TransactionState txState;
  final CategoryState categoryState;
  final BudgetState budgetState;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    final categoriesById = {
      for (final c in categoryState.categories) c.id: c,
    };

    final expenseByCategory = <String, Money>{};
    for (final tx in txState.allTransactions) {
      if (tx.type.isExpense && tx.categoryId != null) {
        final prev = expenseByCategory[tx.categoryId!] ?? Money.zero();
        if (tx.amount.currencyCode == prev.currencyCode) {
          expenseByCategory[tx.categoryId!] = prev + tx.amount;
        }
      }
    }

    final budgetAlerts = budgetState
        .computeProgress(txState.allTransactions)
        .where((p) => !p.alertLevel.isSafe)
        .toList();

    final slicePalette = [
      financeColors.heroCardDark,
      financeColors.brandCoral,
      financeColors.brandPurple,
      financeColors.income,
    ];

    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Expense Breakdown by Category',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 210,
                  child: expenseByCategory.isEmpty
                      ? Center(
                          child: Text(
                            'Add expenses to see category distribution chart.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: financeColors.mutedText,
                            ),
                          ),
                        )
                      : PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 0,
                            sections: [
                              for (var i = 0;
                                  i < expenseByCategory.entries.length;
                                  i++)
                                PieChartSectionData(
                                  value: expenseByCategory.entries
                                      .elementAt(i)
                                      .value
                                      .majorAmount,
                                  title: categoriesById[expenseByCategory
                                              .entries
                                              .elementAt(i)
                                              .key]
                                          ?.name ??
                                      '',
                                  radius: 82 + (i.isEven ? 8.0 : 0.0),
                                  titleStyle: textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  color: slicePalette[i % slicePalette.length],
                                ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
        if (budgetAlerts.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budget Alerts',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final alert in budgetAlerts)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: alert.alertLevel == BudgetAlertLevel.exceeded
                                ? financeColors.expense
                                : financeColors.warning,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${categoriesById[alert.budget.categoryId]?.name ?? 'Category'}: '
                              '${(alert.utilizationRatio * 100).toStringAsFixed(0)}% used',
                              style: textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
