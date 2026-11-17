import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_bottom_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_top_cards.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

class TrendsAnalyticsPage extends StatefulWidget {
  const TrendsAnalyticsPage({super.key});

  @override
  State<TrendsAnalyticsPage> createState() => _TrendsAnalyticsPageState();
}

class _TrendsAnalyticsPageState extends State<TrendsAnalyticsPage> {
  TrendTimePeriod _selectedPeriod = TrendTimePeriod.weekly;

  void _openDetailedLog(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.transactions);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryState = context.watch<CategoryCubit>().state;
    final txState = context.watch<TransactionBloc>().state;
    final budgetState = context.watch<BudgetCubit>().state;
    final settingsCode = context
        .watch<SettingsCubit?>()
        ?.state
        .settings
        .primaryCurrencyCode;

    final budgetProgressList =
        budgetState.computeProgress(txState.allTransactions);

    final summary = TrendsAnalyticsCalculator.compute(
      period: _selectedPeriod,
      transactions: txState.allTransactions,
      categories: categoryState.categories,
      budgetProgressList: budgetProgressList,
      primaryCurrencyCode: settingsCode,
    );

    final windowInfo = AdaptiveWindowInfo.of(context);
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Scaffold(
      appBar: const PlainTopBar(
        title: 'Advance Expense Manager',
        showBackButton: true,
        showTrendButton: false,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Trends & Analytics',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: financeColors.onSurface,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Intelligent breakdown of your financial trajectory',
              style: TextStyle(
                fontSize: 12,
                color: financeColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TrendPeriodSelector(
              selectedPeriod: _selectedPeriod,
              onPeriodChanged: (period) {
                setState(() => _selectedPeriod = period);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: windowInfo.showTwoPanes
                  ? AdaptiveSplitView(
                      primaryPane: ListView(
                        children: [
                          CashFlowAnalysisCard(series: summary.cashFlowSeries),
                          const SizedBox(height: AppSpacing.md),
                          PerformanceMonitorCard(summary: summary),
                        ],
                      ),
                      secondaryPane: ListView(
                        children: [
                          TopSpendingCategoriesCard(
                            topCategories: summary.topCategories,
                            totalCompactLabel: summary.topCategoriesCompactLabel,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AiProjectedSavingPlanCard(summary: summary),
                          const SizedBox(height: AppSpacing.lg),
                          TrendIndicatorsSection(
                            indicators: summary.trendIndicators,
                            onViewDetailedLogTap: () =>
                                _openDetailedLog(context),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 32),
                      children: [
                        CashFlowAnalysisCard(series: summary.cashFlowSeries),
                        const SizedBox(height: AppSpacing.md),
                        PerformanceMonitorCard(summary: summary),
                        const SizedBox(height: AppSpacing.md),
                        TopSpendingCategoriesCard(
                          topCategories: summary.topCategories,
                          totalCompactLabel: summary.topCategoriesCompactLabel,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AiProjectedSavingPlanCard(summary: summary),
                        const SizedBox(height: AppSpacing.lg),
                        TrendIndicatorsSection(
                          indicators: summary.trendIndicators,
                          onViewDetailedLogTap: () => _openDetailedLog(context),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
