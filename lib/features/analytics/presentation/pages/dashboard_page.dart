import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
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
      appBar: AppBar(
        title: const Text('Dashboard & Analytics'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: AdaptiveSplitView(
          primaryPane: _DashboardPrimarySummaryPane(
            accountState: accountState,
            txState: txState,
            categoryState: categoryState,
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
  });

  final AccountState accountState;
  final TransactionState txState;
  final CategoryState categoryState;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    final recentTransactions = txState.allTransactions.take(5).toList();
    final categoriesById = {
      for (final c in categoryState.categories) c.id: c,
    };

    return ListView(
      children: [
        Card(
          color: colorScheme.primaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Net Worth', style: textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  accountState.totalNetWorth.format(),
                  key: const Key('dashboard_net_worth_text'),
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 24,
                  runSpacing: 8,
                  children: [
                    _CompactStat(
                      label: 'Total Income',
                      value: txState.filteredTotalIncome.format(),
                      color: financeColors.income,
                    ),
                    _CompactStat(
                      label: 'Total Expenses',
                      value: txState.filteredTotalExpense.format(),
                      color: financeColors.expense,
                    ),
                    _CompactStat(
                      label: 'Net Cashflow',
                      value: txState.filteredNetCashflow.format(),
                      color: txState.filteredNetCashflow.isNegative
                          ? financeColors.expense
                          : financeColors.income,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recent Transactions', style: textTheme.titleMedium),
                const SizedBox(height: 12),
                if (recentTransactions.isEmpty)
                  Text(
                    'No transactions recorded yet.',
                    style: textTheme.bodyMedium,
                  )
                else
                  for (final tx in recentTransactions)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: (tx.type.isExpense
                                    ? financeColors.expense
                                    : tx.type.isIncome
                                        ? financeColors.income
                                        : financeColors.transfer)
                                .withValues(alpha: 0.15),
                            child: Icon(
                              tx.type.isTransfer
                                  ? Icons.swap_horiz
                                  : FinanceIconRegistry.fromKey(
                                      categoriesById[tx.categoryId]?.iconKey ??
                                          'category',
                                    ),
                              size: 16,
                              color: tx.type.isExpense
                                  ? financeColors.expense
                                  : tx.type.isIncome
                                      ? financeColors.income
                                      : financeColors.transfer,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              tx.title,
                              style: textTheme.bodyMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              tx.amount.format(),
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: tx.type.isExpense
                                    ? financeColors.expense
                                    : tx.type.isIncome
                                        ? financeColors.income
                                        : financeColors.transfer,
                              ),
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

    return ListView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Expense Breakdown by Category',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: expenseByCategory.isEmpty
                      ? Center(
                          child: Text(
                            'Add expenses to see category distribution chart.',
                            style: textTheme.bodyMedium,
                          ),
                        )
                      : PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 36,
                            sections: [
                              for (final entry in expenseByCategory.entries)
                                PieChartSectionData(
                                  value: entry.value.majorAmount,
                                  title: categoriesById[entry.key]?.name ?? '',
                                  radius: 52,
                                  titleStyle: textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  color: Color(
                                    categoriesById[entry.key]?.colorValue ??
                                        0xFF0F766E,
                                  ),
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
                  Text('Budget Alerts', style: textTheme.titleMedium),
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

class _CompactStat extends StatelessWidget {
  const _CompactStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: textTheme.bodySmall),
        Text(
          value,
          style: textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
