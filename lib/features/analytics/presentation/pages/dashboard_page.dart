import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/accounts/presentation/bloc/account_bloc.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_middle_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/dashboard_top_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/recent_transactions_card.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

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
    );
    final categoriesById = {for (final c in categoryState.categories) c.id: c};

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
      appBar: const PlainTopBar(title: 'Expense Manager'),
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
    required this.recentTransactions,
    this.primaryCurrencyCode,
  });

  final DashboardSummaryMetrics metrics;
  final List<BudgetProgress> budgetProgressList;
  final Map<String, Category> categoriesById;
  final List<TransactionEntity> recentTransactions;
  final String? primaryCurrencyCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 72),
      children: [
        HeroBalanceOverviewCard(
          metrics: metrics,
          balanceKey: const Key('dashboard_net_worth_text'),
        ),
        const SizedBox(height: AppSpacing.md),
        /*AiCoachInsightCard(
          headline: metrics.aiCoachHeadline,
          highlight: metrics.aiCoachHighlight,
          onViewInsightsTap: () => context.go(AppRoutes.budgets),
        ),
        const SizedBox(height: AppSpacing.md),*/
        TodayCashflowBanner.fromMetrics(
          metrics: metrics,
          currencyCode: primaryCurrencyCode,
        ),
        const SizedBox(height: AppSpacing.lg),
        PlanningAndBillsSection(
          plannedBills: metrics.plannedBills,
          onViewAllTap: () => context.go(AppRoutes.accounts),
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
        const SizedBox(height: AppSpacing.lg),
        /*
        GoalsAndWealthCard(metrics: metrics),
        const SizedBox(height: AppSpacing.lg),*/
        RecentTransactionsCard(
          transactions: recentTransactions,
          categoriesById: categoriesById,
          onSeeHistoryTap: () => context.go(AppRoutes.transactions),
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
  });

  final DashboardSummaryMetrics metrics;
  final List<TransactionEntity> recentTransactions;
  final Map<String, Category> categoriesById;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        HeroBalanceOverviewCard(
          metrics: metrics,
          balanceKey: const Key('dashboard_net_worth_text'),
        ),
        const SizedBox(height: AppSpacing.md),
        AiCoachInsightCard(
          headline: metrics.aiCoachHeadline,
          highlight: metrics.aiCoachHighlight,
          onViewInsightsTap: () => context.go(AppRoutes.budgets),
        ),
        const SizedBox(height: AppSpacing.md),
        TodayCashflowBanner.fromMetrics(
          metrics: metrics,
          currencyCode: context.watchPrimaryCurrencyCode(),
        ),
        const SizedBox(height: AppSpacing.lg),
        RecentTransactionsCard(
          transactions: recentTransactions,
          categoriesById: categoriesById,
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
        PlanningAndBillsSection(
          plannedBills: metrics.plannedBills,
          onViewAllTap: () => context.go(AppRoutes.accounts),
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
        /* Till the goals and wealth card is implemented, we will not show it
        const SizedBox(height: AppSpacing.lg),
        GoalsAndWealthCard(metrics: metrics),
        */
      ],
    );
  }
}
