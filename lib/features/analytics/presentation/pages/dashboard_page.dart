import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/adaptive_scaffold_shell.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_middle_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_top_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/monthly_spend_chart_card.dart';
import 'package:ispend/features/analytics/presentation/widgets/recent_transactions_card.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

/// Home: glass total balance → month bars → recent transactions.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final accountState = context.watch<AccountBloc>().state;
    final categoryState = context.watch<CategoryCubit>().state;
    final txState = context.watch<TransactionBloc>().state;
    final budgetState = context.watch<BudgetCubit>().state;
    final settingsState = context.watch<SettingsCubit?>()?.state;

    final budgetProgressList = budgetState.computeProgress(
      txState.allTransactions,
      primaryCurrencyCode: settingsState?.settings.primaryCurrencyCode,
    );
    final categoriesById = {for (final c in categoryState.categories) c.id: c};
    final accountsById = {for (final a in accountState.accounts) a.id: a};

    final primaryCurrencyCode = settingsState?.settings.primaryCurrencyCode;
    final metrics = DashboardMetricsCalculator.compute(
      accounts: accountState.accounts,
      transactions: txState.allTransactions,
      categories: categoryState.categories,
      budgetProgressList: budgetProgressList,
      primaryCurrencyCode: primaryCurrencyCode,
    );

    final windowInfo = AdaptiveWindowInfo.of(context);

    return Scaffold(
      appBar: const PlainTopBar(
        title: 'Home',
        showTrendButton: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: windowInfo.showTwoPanes
            ? AdaptiveSplitView(
                primaryPane: _DashboardPrimaryPane(
                  metrics: metrics,
                  recentTransactions: txState.allTransactions,
                  categoriesById: categoriesById,
                  accountsById: accountsById,
                  accounts: accountState.accounts,
                  primaryCurrencyCode: primaryCurrencyCode,
                ),
                secondaryPane: _DashboardSecondaryPane(
                  metrics: metrics,
                  budgetProgressList: budgetProgressList,
                  categoriesById: categoriesById,
                  primaryCurrencyCode: primaryCurrencyCode,
                ),
              )
            : _DashboardSingleColumnView(
                metrics: metrics,
                budgetProgressList: budgetProgressList,
                categoriesById: categoriesById,
                accountsById: accountsById,
                accounts: accountState.accounts,
                recentTransactions: txState.allTransactions,
                primaryCurrencyCode: primaryCurrencyCode,
              ),
      ),
    );
  }
}

class _DashboardSingleColumnView extends StatelessWidget {
  const _DashboardSingleColumnView({
    required this.metrics,
    required this.budgetProgressList,
    required this.categoriesById,
    required this.accountsById,
    required this.accounts,
    required this.recentTransactions,
    this.primaryCurrencyCode,
  });

  final DashboardSummaryMetrics metrics;
  final List<BudgetProgress> budgetProgressList;
  final Map<String, Category> categoriesById;
  final Map<String, Account> accountsById;
  final List<Account> accounts;
  final List<TransactionEntity> recentTransactions;
  final String? primaryCurrencyCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(
        bottom: AdaptiveScaffoldShell.contentBottomInset,
      ),
      children: [
        HeroBalanceCarousel(
          metrics: metrics,
          accounts: accounts,
          balanceKey: const Key('dashboard_net_worth_text'),
          onAccountTap: (_) => context.go(AppRoutes.accounts),
        ),
        const SizedBox(height: AppSpacing.lg),
        MonthlySpendBarChartCard(
          transactions: recentTransactions,
          primaryCurrencyCode: primaryCurrencyCode,
          onSeeTrendsTap: () => context.push(AppRoutes.trends),
        ),
        const SizedBox(height: AppSpacing.lg),
        RecentTransactionsCard(
          transactions: recentTransactions,
          categoriesById: categoriesById,
          accountsById: accountsById,
          onSeeHistoryTap: () => context.go(AppRoutes.transactions),
        ),
        const SizedBox(height: AppSpacing.lg),
        BudgetProgressSummaryCard(
          budgetProgressList: budgetProgressList,
          categoriesById: categoriesById,
          spendingTrendBars: metrics.spendingTrendBars,
          largestExpenseTitle: metrics.largestExpenseTitle,
          largestExpenseFormatted: metrics.largestExpenseAmount?.format(
            currencyCode: primaryCurrencyCode,
          ),
          onEditBudgetsTap: () => context.go(AppRoutes.budgets),
        ),
      ],
    );
  }
}

class _DashboardPrimaryPane extends StatelessWidget {
  const _DashboardPrimaryPane({
    required this.metrics,
    required this.recentTransactions,
    required this.categoriesById,
    required this.accountsById,
    required this.accounts,
    this.primaryCurrencyCode,
  });

  final DashboardSummaryMetrics metrics;
  final List<TransactionEntity> recentTransactions;
  final Map<String, Category> categoriesById;
  final Map<String, Account> accountsById;
  final List<Account> accounts;
  final String? primaryCurrencyCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        HeroBalanceCarousel(
          metrics: metrics,
          accounts: accounts,
          balanceKey: const Key('dashboard_net_worth_text'),
          onAccountTap: (_) => context.go(AppRoutes.accounts),
        ),
        const SizedBox(height: AppSpacing.lg),
        MonthlySpendBarChartCard(
          transactions: recentTransactions,
          primaryCurrencyCode: primaryCurrencyCode,
          onSeeTrendsTap: () => context.push(AppRoutes.trends),
        ),
        const SizedBox(height: AppSpacing.lg),
        RecentTransactionsCard(
          transactions: recentTransactions,
          categoriesById: categoriesById,
          accountsById: accountsById,
          onSeeHistoryTap: () => context.go(AppRoutes.transactions),
        ),
      ],
    );
  }
}

class _DashboardSecondaryPane extends StatelessWidget {
  const _DashboardSecondaryPane({
    required this.metrics,
    required this.budgetProgressList,
    required this.categoriesById,
    this.primaryCurrencyCode,
  });

  final DashboardSummaryMetrics metrics;
  final List<BudgetProgress> budgetProgressList;
  final Map<String, Category> categoriesById;
  final String? primaryCurrencyCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        BudgetProgressSummaryCard(
          budgetProgressList: budgetProgressList,
          categoriesById: categoriesById,
          spendingTrendBars: metrics.spendingTrendBars,
          largestExpenseTitle: metrics.largestExpenseTitle,
          largestExpenseFormatted: metrics.largestExpenseAmount?.format(
            currencyCode: primaryCurrencyCode,
          ),
          onEditBudgetsTap: () => context.go(AppRoutes.budgets),
        ),
      ],
    );
  }
}
