import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/section_header.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';

/// `TOP SPENDING CATEGORIES` card with left Donut `PieChart` (centered `Total $4.2k`)
/// and right ranked category breakdown (`● Housing 45%`, `● Grocery 30%`, `● Travel 25%`).
class TopSpendingCategoriesCard extends StatelessWidget {
  const TopSpendingCategoriesCard({
    required this.topCategories,
    required this.totalCompactLabel,
    super.key,
  });

  final List<CategorySpendShare> topCategories;
  final String totalCompactLabel;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final palette = [
      financeColors.onSurface,
      financeColors.income,
      financeColors.expense,
    ];

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'TOP SPENDING CATEGORIES',
            style: AppTheme.labelMdStyle(
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 38,
                        sections: topCategories.isEmpty
                            ? [
                                PieChartSectionData(
                                  value: 100,
                                  title: '',
                                  radius: 14,
                                  color: financeColors.surfaceContainerLow,
                                ),
                              ]
                            : [
                                for (var i = 0; i < topCategories.length; i++)
                                  PieChartSectionData(
                                    value: topCategories[i].amount.majorAmount >
                                            0
                                        ? topCategories[i].amount.majorAmount
                                        : 1,
                                    title: '',
                                    radius: 14,
                                    color: palette[i % palette.length],
                                  ),
                              ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 10,
                            color: financeColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          totalCompactLabel,
                          style: AppTheme.dataMonoStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: financeColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: topCategories.isEmpty
                    ? Text(
                        'No category spending recorded for this month.',
                        style: TextStyle(
                          fontSize: 12,
                          color: financeColors.onSurfaceVariant,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < topCategories.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: palette[i % palette.length],
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    topCategories[i].categoryName,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: financeColors.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${topCategories[i].sharePercent}%',
                                  style: AppTheme.dataMonoStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: financeColors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Projected saving plan card with trajectory narrative and 2-column
/// tonal metric boxes (`Next Month Target` & `Confidence Score`).
class AiProjectedSavingPlanCard extends StatelessWidget {
  const AiProjectedSavingPlanCard({
    required this.summary,
    super.key,
  });

  final TrendsAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: financeColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.auto_graph_rounded,
                  size: 18,
                  color: financeColors.onSurface,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Projected Saving Plan',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: financeColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (summary.projectedAnnualExtraSavings.isZero)
            Text(
              'Not enough net savings this month yet to project a yearly total.',
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color: financeColors.onSurfaceVariant,
              ),
            )
          else
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: financeColors.onSurfaceVariant,
                ),
                children: [
                  const TextSpan(
                    text:
                        'If this month\'s net savings continue, you are on track to save about ',
                  ),
                  TextSpan(
                    text: summary.projectedAnnualExtraSavings.format(
                      currencyCode: currencyCode,
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: financeColors.income,
                      backgroundColor:
                          financeColors.income.withValues(alpha: 0.12),
                    ),
                  ),
                  const TextSpan(text: ' over the next year.'),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SurfaceCard(
                  tier: SurfaceCardTier.tonalLow,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Next Month\nTarget',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          color: financeColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          summary.nextMonthTargetSavings.format(
                            currencyCode: currencyCode,
                          ),
                          style: AppTheme.dataMonoStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: financeColors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SurfaceCard(
                  tier: SurfaceCardTier.tonalLow,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Confidence\nScore',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          color: financeColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${summary.confidenceScorePercent}%',
                        style: AppTheme.dataMonoStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: financeColors.income,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// `Trend Indicators` section with `View Detailed Log` action and transaction rows
/// showing date, category, signed amount, and trajectory status (`Stabilizing`, `Recurring`).
class TrendIndicatorsSection extends StatelessWidget {
  const TrendIndicatorsSection({
    required this.indicators,
    this.onViewDetailedLogTap,
    super.key,
  });

  final List<TrendIndicatorEntry> indicators;
  final VoidCallback? onViewDetailedLogTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Trend Indicators',
          actionLabel: 'View Detailed Log',
          onActionTap: onViewDetailedLogTap,
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: indicators.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    'No trend indicators available yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: financeColors.onSurfaceVariant,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < indicators.length; i++) ...[
                      if (i > 0) const Divider(height: 20),
                      _TrendIndicatorRow(entry: indicators[i]),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _TrendIndicatorRow extends StatelessWidget {
  const _TrendIndicatorRow({required this.entry});

  final TrendIndicatorEntry entry;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final currencyCode = context.watchPrimaryCurrencyCode();
    final tx = entry.transaction;
    final isIncome = tx.type.isIncome;
    final isExpense = tx.type.isExpense;

    final amountColor = isIncome
        ? financeColors.income
        : isExpense
            ? financeColors.expense
            : financeColors.onSurface;

    final prefix = isIncome
        ? '+'
        : isExpense
            ? '-'
            : '⇄ ';

    final dateLabel = DateFormat('MMM d, yyyy').format(tx.occurredAt.toLocal());

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: financeColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            FinanceIconRegistry.fromKey(entry.iconKey),
            size: 18,
            color: financeColors.onSurface,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tx.title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: financeColors.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$dateLabel •\nCategory: ${entry.categoryName}',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  color: financeColors.onSurfaceVariant,
                ),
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
                '$prefix${tx.amount.format(currencyCode: currencyCode)}',
                overflow: TextOverflow.ellipsis,
                style: AppTheme.dataMonoStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: amountColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                entry.statusLabel,
                style: TextStyle(
                  fontSize: 11,
                  color: financeColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
