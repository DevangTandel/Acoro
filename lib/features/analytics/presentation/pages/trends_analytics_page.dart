import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/responsive/adaptive_layout.dart';
import 'package:ispend/core/responsive/adaptive_window_info.dart';
import 'package:ispend/core/router/app_router.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/plain_top_bar.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_bottom_cards.dart';
import 'package:ispend/features/analytics/presentation/widgets/trends_top_cards.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

class TrendsAnalyticsPage extends StatefulWidget {
  const TrendsAnalyticsPage({super.key});

  @override
  State<TrendsAnalyticsPage> createState() => _TrendsAnalyticsPageState();
}

class _TrendsAnalyticsPageState extends State<TrendsAnalyticsPage> {
  TrendTimePeriod _selectedPeriod = TrendTimePeriod.weekly;
  _AnalysisMemo? _memo;

  /// Budget progress and the Analysis summary for one period.
  ///
  /// Kept on this route only. Home keeps its own memo. Reused until the
  /// ledger, budget month, period, primary currency, or local day changes.
  _AnalysisMemo _memoFor({
    required List<TransactionEntity> transactions,
    required List<Category> categories,
    required BudgetState budgetState,
    required String? primaryCurrencyCode,
  }) {
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final budgets = budgetState.budgets;
    final cached = _memo;
    if (cached != null &&
        cached.transactions == transactions &&
        cached.categories == categories &&
        cached.budgets == budgets &&
        cached.budgetYear == budgetState.year &&
        cached.budgetMonth == budgetState.month &&
        cached.period == _selectedPeriod &&
        cached.primaryCurrencyCode == primaryCurrencyCode &&
        cached.day == day) {
      return cached;
    }

    final budgetProgressList = budgetState.computeProgress(
      transactions,
      primaryCurrencyCode: primaryCurrencyCode,
    );
    final summary = TrendsAnalyticsCalculator.compute(
      period: _selectedPeriod,
      transactions: transactions,
      categories: categories,
      budgetProgressList: budgetProgressList,
      primaryCurrencyCode: primaryCurrencyCode,
      budgetYear: budgetState.year,
      budgetMonth: budgetState.month,
    );
    final next = _AnalysisMemo(
      transactions: transactions,
      categories: categories,
      budgets: budgets,
      budgetYear: budgetState.year,
      budgetMonth: budgetState.month,
      period: _selectedPeriod,
      primaryCurrencyCode: primaryCurrencyCode,
      day: day,
      summary: summary,
    );
    _memo = next;
    return next;
  }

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
    final primaryCurrencyCode = context.select<SettingsCubit?, String?>(
      (cubit) => cubit?.state.settings.primaryCurrencyCode,
    );
    final memo = _memoFor(
      transactions: txState.allTransactions,
      categories: categoryState.categories,
      budgetState: budgetState,
      primaryCurrencyCode: primaryCurrencyCode,
    );
    final summary = memo.summary;

    final windowInfo = AdaptiveWindowInfo.of(context);
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = primaryCurrencyCode ?? CurrencyOption.fallbackCode;

    final spendStatus = MonthSpendStatusCard(
      totalSpent: summary.periodSpend.format(currencyCode: currencyCode),
      windowLabel: summary.spendWindowLabel,
      monthLabel: summary.periodRangeLabel,
    );

    final donut = TopSpendingCategoriesCard(
      topCategories: summary.topCategories,
      totalCompactLabel: summary.topCategoriesCompactLabel,
      windowLabel: summary.spendWindowLabel,
    );

    final cashFlow = CashFlowAnalysisCard(series: summary.cashFlowSeries);
    final performance = PerformanceMonitorCard(summary: summary);
    final showProjection = summary.period == TrendTimePeriod.monthly;
    final projection = AiProjectedSavingPlanCard(summary: summary);

    return Scaffold(
      appBar: const PlainTopBar(title: 'Analysis', showBackButton: true),
      body: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Spending over time',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: financeColors.onSurface,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              txState.allTransactions.isEmpty
                  ? 'Charts stay empty until you log activity'
                  : 'Income, expenses, and top categories',
              style: TextStyle(
                fontSize: 12,
                color: financeColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (txState.allTransactions.isEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.insights_outlined,
                          size: 44,
                          color: financeColors.onSurface,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No activity to analyze yet',
                          key: const Key('analysis_empty_title'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: financeColors.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Add transactions on Home or Transactions. '
                          'Analysis will show real totals — never invented activity.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: financeColors.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else ...[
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
                            spendStatus,
                            const SizedBox(height: AppSpacing.md),
                            donut,
                            const SizedBox(height: AppSpacing.md),
                            cashFlow,
                          ],
                        ),
                        secondaryPane: ListView(
                          children: [
                            performance,
                            if (showProjection) ...[
                              const SizedBox(height: AppSpacing.md),
                              projection,
                            ],
                            const SizedBox(height: AppSpacing.md),
                            TextButton(
                              onPressed: () => _openDetailedLog(context),
                              child: const Text('View transactions'),
                            ),
                          ],
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 32),
                        children: [
                          spendStatus,
                          const SizedBox(height: AppSpacing.md),
                          donut,
                          const SizedBox(height: AppSpacing.md),
                          cashFlow,
                          const SizedBox(height: AppSpacing.md),
                          performance,
                          if (showProjection) ...[
                            const SizedBox(height: AppSpacing.md),
                            projection,
                          ],
                          const SizedBox(height: AppSpacing.md),
                          TextButton(
                            onPressed: () => _openDetailedLog(context),
                            child: const Text('View transactions'),
                          ),
                        ],
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnalysisMemo {
  const _AnalysisMemo({
    required this.transactions,
    required this.categories,
    required this.budgets,
    required this.budgetYear,
    required this.budgetMonth,
    required this.period,
    required this.primaryCurrencyCode,
    required this.day,
    required this.summary,
  });

  final List<TransactionEntity> transactions;
  final List<Category> categories;
  final List<BudgetEntity> budgets;
  final int budgetYear;
  final int budgetMonth;
  final TrendTimePeriod period;
  final String? primaryCurrencyCode;
  final DateTime day;
  final TrendsAnalyticsSummary summary;
}
