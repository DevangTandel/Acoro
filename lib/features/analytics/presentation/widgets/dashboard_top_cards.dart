import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';

/// Reusable metric tile used inside the 2x2 grid of [HeroBalanceOverviewCard]
/// (`INCOME`, `EXPENSES`, `SAVINGS RATE`, `NET WORTH`).
class MetricStatTile extends StatelessWidget {
  const MetricStatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBackgroundColor,
    this.valueColor,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBackgroundColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SurfaceCard(
      tier: SurfaceCardTier.tonalLow,
      padding: const EdgeInsets.all(12),
      borderRadius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 12, color: iconColor),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.labelMdStyle(
                    fontSize: 10,
                    color: valueColor ?? financeColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.dataMonoStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: valueColor ?? financeColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hero "Current Balance" card with watermark icon, circular health score arc,
/// and 2x2 [MetricStatTile] grid (`INCOME`, `EXPENSES`, `SAVINGS RATE`, `NET WORTH`).
class HeroBalanceOverviewCard extends StatelessWidget {
  const HeroBalanceOverviewCard({
    required this.metrics,
    this.balanceKey,
    super.key,
  });

  final DashboardSummaryMetrics metrics;
  final Key? balanceKey;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final incomePrefix = metrics.monthlyIncome.isPositive ? '+' : '';
    final expensePrefix = metrics.monthlyExpenses.isPositive ? '-' : '';

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Stack(
        children: [
          // Subtle watermark wallet icon in the top-right background
          Positioned(
            top: 0,
            right: 40,
            child: Icon(
              Icons.account_balance_wallet_outlined,
              size: 96,
              color: financeColors.onSurface.withValues(alpha: 0.04),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CURRENT BALANCE',
                          style: AppTheme.labelMdStyle(
                            color: financeColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            metrics.currentBalance.format(),
                            key: balanceKey,
                            style: AppTheme.dataMonoStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: financeColors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _HealthScoreArcBadge(
                    score: metrics.financialHealthScore,
                    color: financeColors.income,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: MetricStatTile(
                      label: 'INCOME',
                      value: '$incomePrefix${metrics.monthlyIncome.format()}',
                      icon: Icons.arrow_downward_rounded,
                      iconColor: financeColors.income,
                      iconBackgroundColor:
                          financeColors.income.withValues(alpha: 0.14),
                      valueColor: financeColors.income,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: MetricStatTile(
                      label: 'EXPENSES',
                      value:
                          '$expensePrefix${metrics.monthlyExpenses.format()}',
                      icon: Icons.arrow_upward_rounded,
                      iconColor: financeColors.expense,
                      iconBackgroundColor:
                          financeColors.expense.withValues(alpha: 0.14),
                      valueColor: financeColors.expense,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: MetricStatTile(
                      label: 'SAVINGS RATE',
                      value:
                          '${metrics.savingsRatePercent.toStringAsFixed(1)}%',
                      icon: Icons.pie_chart_outline_rounded,
                      iconColor: financeColors.onSurface,
                      iconBackgroundColor:
                          financeColors.onSurface.withValues(alpha: 0.08),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: MetricStatTile(
                      label: 'NET WORTH',
                      value: metrics.netWorth.format(),
                      icon: Icons.account_balance_outlined,
                      iconColor: const Color(0xFF1D4ED8),
                      iconBackgroundColor:
                          const Color(0xFF1D4ED8).withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthScoreArcBadge extends StatelessWidget {
  const _HealthScoreArcBadge({
    required this.score,
    required this.color,
  });

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: (score / 100).clamp(0.0, 1.0),
            strokeWidth: 4,
            backgroundColor: color.withValues(alpha: 0.15),
            color: color,
          ),
          Text(
            '$score',
            style: AppTheme.dataMonoStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// AI Coach insight card (`SurfaceCardTier.aiLayer`) with mint avatar badge,
/// highlighted insight quote, and full-width primary `#000000` `View Insights` button.
class AiCoachInsightCard extends StatelessWidget {
  const AiCoachInsightCard({
    required this.headline,
    required this.highlight,
    this.onViewInsightsTap,
    super.key,
  });

  final String headline;
  final String highlight;
  final VoidCallback? onViewInsightsTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return SurfaceCard(
      tier: SurfaceCardTier.aiLayer,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: financeColors.aiContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 15,
                  color: financeColors.aiAccent,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'AI COACH',
                style: AppTheme.labelMdStyle(color: financeColors.aiAccent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '"$headline $highlight"',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: financeColors.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 40,
            child: FilledButton(
              key: const Key('ai_coach_view_insights_button'),
              style: FilledButton.styleFrom(
                backgroundColor: financeColors.primaryNavy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                ),
              ),
              onPressed: onViewInsightsTap,
              child: const Text(
                'View Insights',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact Level-1 card displaying `CASH FLOW TODAY`, signed daily total, and transaction count.
class TodayCashflowBanner extends StatelessWidget {
  const TodayCashflowBanner({
    required this.todayNetCashflow,
    required this.todayTransactionCount,
    this.isNegative = false,
    super.key,
  });

  factory TodayCashflowBanner.fromMetrics({
    required DashboardSummaryMetrics metrics,
    Key? key,
  }) {
    final formatted = metrics.todayNetCashflow.isPositive
        ? '+${metrics.todayNetCashflow.format()}'
        : metrics.todayNetCashflow.format();
    return TodayCashflowBanner(
      key: key,
      todayNetCashflow: formatted,
      todayTransactionCount: metrics.todayTransactionCount,
      isNegative: metrics.todayNetCashflow.isNegative,
    );
  }

  final String todayNetCashflow;
  final int todayTransactionCount;
  final bool isNegative;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final txLabel = todayTransactionCount == 1
        ? '1 Transaction'
        : '$todayTransactionCount Transactions';

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CASH FLOW TODAY',
            style: AppTheme.labelMdStyle(
              fontSize: 10,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              Text(
                todayNetCashflow,
                key: const Key('today_cashflow_amount_text'),
                style: AppTheme.dataMonoStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: isNegative
                      ? financeColors.expense
                      : financeColors.income,
                ),
              ),
              Text(
                txLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
