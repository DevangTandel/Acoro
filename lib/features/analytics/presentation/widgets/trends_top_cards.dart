import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/section_header.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';

/// 3-option pill switcher (`Weekly` | `Monthly` | `Yearly`) inside a tonal track.
class TrendPeriodSelector extends StatelessWidget {
  const TrendPeriodSelector({
    required this.selectedPeriod,
    required this.onPeriodChanged,
    super.key,
  });

  final TrendTimePeriod selectedPeriod;
  final ValueChanged<TrendTimePeriod> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: financeColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final period in TrendTimePeriod.values)
            Expanded(
              child: GestureDetector(
                key: Key('trend_period_${period.name}'),
                onTap: () => onPeriodChanged(period),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selectedPeriod == period
                        ? financeColors.brandPurple
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    period.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selectedPeriod == period
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: selectedPeriod == period
                          ? Colors.white
                          : financeColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "You have spent $X this week / month / year" for the selected chip.
class MonthSpendStatusCard extends StatelessWidget {
  const MonthSpendStatusCard({
    required this.totalSpent,
    this.windowLabel = 'this month',
    this.utilizationRatio,
    this.monthLabel,
    super.key,
  });

  final String totalSpent;

  /// `this week`, `this month`, or `this year`.
  final String windowLabel;

  /// Budget meter. Omitted on Analysis, where the budget row is labeled separately.
  final double? utilizationRatio;
  final String? monthLabel;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final ratio = utilizationRatio?.clamp(0.0, 1.0);
    final usedPercentStr = ratio == null
        ? null
        : '${(ratio * 100).toStringAsFixed(2)}%';
    final remainingPercentStr = ratio == null
        ? null
        : '${((1.0 - ratio) * 100).toStringAsFixed(2)}%';
    final usedFlex = ratio == null
        ? 0
        : ((ratio * 100).round()).clamp(ratio > 0 ? 12 : 0, 88);
    final remainFlex = ratio == null ? 0 : (100 - usedFlex).clamp(12, 100);

    return Container(
      key: const Key('month_spend_status_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: financeColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: financeColors.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                    children: [
                      const TextSpan(text: 'You have spent '),
                      TextSpan(
                        text: totalSpent,
                        style: TextStyle(color: financeColors.brandCoral),
                      ),
                      TextSpan(text: '\n$windowLabel.'),
                    ],
                  ),
                ),
              ),
              if (monthLabel != null)
                Text(
                  monthLabel!,
                  style: TextStyle(
                    fontSize: 12,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          if (ratio != null) ...[
            const SizedBox(height: 14),
            Container(
              height: 36,
              decoration: BoxDecoration(
                color: financeColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  if (usedFlex > 0)
                    Expanded(
                      flex: usedFlex,
                      child: Container(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: financeColors.brandPurple,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          usedPercentStr!,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    flex: remainFlex,
                    child: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        remainingPercentStr!,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: financeColors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// `CASH FLOW ANALYSIS` card with `Income vs Expenses` subtitle,
/// `● Income` / `● Expenses` legend, and `fl_chart` BarChart across X-axis buckets.
class CashFlowAnalysisCard extends StatelessWidget {
  const CashFlowAnalysisCard({required this.series, super.key});

  final List<CashFlowBucketPoint> series;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    var maxAmount = 0.0;
    for (final pt in series) {
      if (pt.income.majorAmount > maxAmount) {
        maxAmount = pt.income.majorAmount;
      }
      if (pt.expense.majorAmount > maxAmount) {
        maxAmount = pt.expense.majorAmount;
      }
    }
    final chartMaxY = maxAmount > 0 ? maxAmount * 1.2 : 1000.0;

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'CASH FLOW ANALYSIS',
                    style: AppTheme.labelMdStyle(
                      color: financeColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Income vs\nExpenses',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: financeColors.onSurface,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendDot(label: 'Income', color: financeColors.income),
                  const SizedBox(width: 12),
                  _LegendDot(label: 'Expenses', color: financeColors.expense),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: chartMaxY,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: financeColors.outlineVariant.withValues(alpha: 0.6),
                    strokeWidth: 1,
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
                        if (idx < 0 || idx >= series.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            series[idx].label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: financeColors.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < series.length; i++)
                    BarChartGroupData(
                      x: i,
                      barsSpace: 4,
                      barRods: [
                        BarChartRodData(
                          toY: series[i].income.majorAmount > 0
                              ? series[i].income.majorAmount
                              : (chartMaxY * 0.04),
                          width: 8,
                          color: financeColors.income,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                        BarChartRodData(
                          toY: series[i].expense.majorAmount > 0
                              ? series[i].expense.majorAmount
                              : (chartMaxY * 0.04),
                          width: 8,
                          color: financeColors.expense,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: financeColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Month comparison card:
/// 1. Tonal `This Month vs Last` box
/// 2. `Vs budget` utilization row
/// 3. Plain month-over-month note
class PerformanceMonitorCard extends StatelessWidget {
  const PerformanceMonitorCard({required this.summary, super.key});

  final TrendsAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final deltaSign = summary.periodDeltaPercent >= 0 ? '+' : '';
    final deltaLabel =
        '$deltaSign${summary.periodDeltaPercent.toStringAsFixed(1)}%';

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            summary.comparisonTitle.toUpperCase(),
            style: AppTheme.labelMdStyle(color: financeColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          // 1. Tonal "This Month vs Last" box
          SurfaceCard(
            tier: SurfaceCardTier.tonalLow,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  children: [
                    Text(
                      summary.comparisonTitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: financeColors.onSurfaceVariant,
                      ),
                    ),
                    StatusPillBadge(
                      label: deltaLabel,
                      color: financeColors.income,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  summary.periodSpend.format(
                    currencyCode: context.watchPrimaryCurrencyCode(),
                  ),
                  style: AppTheme.dataMonoStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: financeColors.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  child: LinearProgressIndicator(
                    value: summary.periodComparisonProgress.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: Colors.white,
                    color: financeColors.income,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // 2. Budget Utilization row + progress bar
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Text(
                summary.budgetMonthLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
              Text(
                '${summary.budgetUtilizationPercent}%',
                style: AppTheme.dataMonoStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: financeColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            child: LinearProgressIndicator(
              value: summary.budgetUtilizationRatio.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: financeColors.surfaceContainerLow,
              color: financeColors.expense,
            ),
          ),
          const SizedBox(height: 16),
          // 3. Plain month note
          SurfaceCard(
            tier: SurfaceCardTier.tonalLow,
            borderRadius: 14,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.comparedWithLabel,
                  style: AppTheme.labelMdStyle(
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: financeColors.onSurfaceVariant,
                    ),
                    children: [
                      TextSpan(
                        text:
                            'Your ${summary.aiCoachVarianceCategory} spending is ',
                      ),
                      TextSpan(
                        text: summary.aiCoachVariancePercentText,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: financeColors.expense,
                        ),
                      ),
                      TextSpan(text: ' ${summary.aiCoachRecommendationText}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
