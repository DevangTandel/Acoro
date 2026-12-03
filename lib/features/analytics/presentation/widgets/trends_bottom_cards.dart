import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/section_header.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/analytics/domain/services/trends_analytics_calculator.dart';
import 'package:ispend/features/settings/presentation/settings_currency.dart';

/// Fresh-theme donut: coral / charcoal / purple slices + side legend with %.
class TopSpendingCategoriesCard extends StatelessWidget {
  const TopSpendingCategoriesCard({
    required this.topCategories,
    required this.totalCompactLabel,
    this.windowLabel = 'this month',
    super.key,
  });

  final List<CategorySpendShare> topCategories;
  final String totalCompactLabel;

  /// `this week`, `this month`, or `this year`.
  final String windowLabel;

  static List<Color> paletteFor(FinanceColors colors) => [
    colors.brandCoral,
    colors.heroCardDark,
    colors.brandPurple,
  ];

  /// Whole percents hide a real spend when one category dwarfs the others.
  /// A positive amount that rounds to 0% is shown as `<1%`, and a 100% slice
  /// beside that spend is shown as `>99%`.
  static String shareLabel(
    CategorySpendShare share,
    List<CategorySpendShare> shares,
  ) {
    final hasSmallSpend = shares.any(
      (other) => other.amount.minorUnits > 0 && other.sharePercent == 0,
    );
    if (share.amount.minorUnits > 0 && share.sharePercent == 0) {
      return '<1%';
    }
    if (hasSmallSpend && share.sharePercent == 100) {
      return '>99%';
    }
    return '${share.sharePercent}%';
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final palette = paletteFor(financeColors);

    return SurfaceCard(
      key: const Key('top_spending_categories_card'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'TOP SPENDING CATEGORIES',
            style: AppTheme.labelMdStyle(color: financeColors.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            'Where your money went $windowLabel',
            style: TextStyle(
              fontSize: 12,
              color: financeColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 340;
              final donut = SizedBox(
                width: stacked ? 168 : 148,
                height: stacked ? 168 : 148,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: stacked ? 48 : 42,
                        startDegreeOffset: -90,
                        sections: topCategories.isEmpty
                            ? [
                                PieChartSectionData(
                                  value: 100,
                                  title: '',
                                  radius: stacked ? 22 : 20,
                                  color: financeColors.surfaceContainer,
                                ),
                              ]
                            : [
                                for (var i = 0; i < topCategories.length; i++)
                                  PieChartSectionData(
                                    value:
                                        topCategories[i].amount.majorAmount > 0
                                        ? topCategories[i].amount.majorAmount
                                        : 1,
                                    title: TopSpendingCategoriesCard.shareLabel(
                                      topCategories[i],
                                      topCategories,
                                    ),
                                    radius: stacked ? 24 : 22,
                                    color: palette[i % palette.length],
                                    titleStyle: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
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
                            fontSize: 11,
                            color: financeColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          totalCompactLabel,
                          style: AppTheme.dataMonoStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: financeColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              final legend = topCategories.isEmpty
                  ? Text(
                      'No category spending recorded for $windowLabel.',
                      style: TextStyle(
                        fontSize: 12,
                        color: financeColors.onSurfaceVariant,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < topCategories.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: palette[i % palette.length],
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  topCategories[i].categoryName,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: financeColors.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                TopSpendingCategoriesCard.shareLabel(
                                  topCategories[i],
                                  topCategories,
                                ),
                                style: AppTheme.dataMonoStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: financeColors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    );

              if (stacked) {
                return Column(
                  children: [donut, const SizedBox(height: 16), legend],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  donut,
                  const SizedBox(width: 20),
                  Expanded(child: legend),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Simple projection: if this month's net savings continue.
class AiProjectedSavingPlanCard extends StatelessWidget {
  const AiProjectedSavingPlanCard({required this.summary, super.key});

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
          Text(
            'If this month continues',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: financeColors.onSurface,
            ),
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
                  fontSize: 13,
                  height: 1.45,
                  color: financeColors.onSurfaceVariant,
                ),
                children: [
                  const TextSpan(text: 'You could save about '),
                  TextSpan(
                    text: summary.projectedAnnualExtraSavings.format(
                      currencyCode: currencyCode,
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: financeColors.income,
                    ),
                  ),
                  const TextSpan(text: ' over the next year.'),
                ],
              ),
            ),
          const SizedBox(height: 14),
          SurfaceCard(
            tier: SurfaceCardTier.tonalLow,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Next month at this pace',
                        style: TextStyle(
                          fontSize: 11,
                          color: financeColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        summary.nextMonthTargetSavings.format(
                          currencyCode: currencyCode,
                        ),
                        style: AppTheme.dataMonoStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: financeColors.onSurface,
                        ),
                      ),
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

/// Optional list of recent trend-tagged transactions (kept for tests / reuse).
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
    final currencyCode = context.watchPrimaryCurrencyCode();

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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            children: [
              for (var i = 0; i < indicators.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: financeColors.brandPurple.withValues(
                            alpha: 0.12,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          FinanceIconRegistry.fromKey(indicators[i].iconKey),
                          size: 18,
                          color: financeColors.brandPurple,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              indicators[i].transaction.title,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: financeColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${indicators[i].categoryName} · ${DateFormat('MMM d').format(indicators[i].transaction.occurredAt.toLocal())}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: financeColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            indicators[i].transaction.type.isIncome
                                ? '+${indicators[i].transaction.amount.format(currencyCode: currencyCode)}'
                                : indicators[i].transaction.type.isExpense
                                ? '-${indicators[i].transaction.amount.format(currencyCode: currencyCode)}'
                                : indicators[i].transaction.amount.format(
                                    currencyCode: currencyCode,
                                  ),
                            style: AppTheme.dataMonoStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: indicators[i].transaction.type.isIncome
                                  ? financeColors.income
                                  : financeColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            indicators[i].statusLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: financeColors.brandPurple,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
