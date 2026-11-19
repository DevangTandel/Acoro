import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Home analytics: coral Year chip + 12 rounded month spend bars (active = purple).
class MonthlySpendBarChartCard extends StatefulWidget {
  const MonthlySpendBarChartCard({
    required this.transactions,
    this.primaryCurrencyCode,
    this.referenceDate,
    this.onSeeTrendsTap,
    super.key,
  });

  final List<TransactionEntity> transactions;
  final String? primaryCurrencyCode;
  final DateTime? referenceDate;
  final VoidCallback? onSeeTrendsTap;

  @override
  State<MonthlySpendBarChartCard> createState() =>
      _MonthlySpendBarChartCardState();
}

class _MonthlySpendBarChartCardState extends State<MonthlySpendBarChartCard> {
  late int _selectedYear;

  @override
  void initState() {
    super.initState();
    final years = DashboardMetricsCalculator.availableTransactionYears(
      transactions: widget.transactions,
      referenceDate: widget.referenceDate,
    );
    _selectedYear = years.first;
  }

  @override
  void didUpdateWidget(covariant MonthlySpendBarChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final years = DashboardMetricsCalculator.availableTransactionYears(
      transactions: widget.transactions,
      referenceDate: widget.referenceDate,
    );
    if (!years.contains(_selectedYear)) {
      _selectedYear = years.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final nowLocal = (widget.referenceDate ?? DateTime.now()).toLocal();
    final years = DashboardMetricsCalculator.availableTransactionYears(
      transactions: widget.transactions,
      referenceDate: widget.referenceDate,
    );
    final bars = DashboardMetricsCalculator.monthlyExpenseBars(
      transactions: widget.transactions,
      year: _selectedYear,
      primaryCurrencyCode: widget.primaryCurrencyCode,
    );

    var maxY = 0.0;
    for (final bar in bars) {
      if (bar.amountMajor > maxY) maxY = bar.amountMajor;
    }
    // Extra headroom so always-on bar labels don't clip the rod tops.
    final chartMaxY = maxY > 0 ? maxY * 1.32 : 100.0;

    final activeMonth =
        _selectedYear == nowLocal.year ? nowLocal.month : null;

    return SurfaceCard(
      key: const Key('monthly_spend_chart_card'),
      borderRadius: AppSpacing.radiusMd,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final yearChip = PopupMenuButton<int>(
                key: const Key('monthly_spend_year_chip'),
                initialValue: _selectedYear,
                onSelected: (year) => setState(() => _selectedYear = year),
                itemBuilder: (context) => [
                  for (final year in years)
                    PopupMenuItem<int>(
                      value: year,
                      child: Text('Year - $year'),
                    ),
                ],
                child: Material(
                  color: financeColors.brandCoral,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  elevation: 1,
                  shadowColor: const Color.fromRGBO(15, 23, 42, 0.18),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            constraints.maxWidth < 220
                                ? '$_selectedYear'
                                : 'Year - $_selectedYear',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );

              final titleStyle = TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: financeColors.onSurface,
              );
              final seeTrends = widget.onSeeTrendsTap == null
                  ? null
                  : InkWell(
                      key: const Key('monthly_spend_see_trends'),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      onTap: widget.onSeeTrendsTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: 2,
                        ),
                        child: Text(
                          'Analysis',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: financeColors.brandPurple,
                          ),
                        ),
                      ),
                    );

              if (constraints.maxWidth < 340) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Analytics',
                            style: titleStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ?seeTrends,
                      ],
                    ),
                    const SizedBox(height: 10),
                    yearChip,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: Text(
                      'Analytics',
                      style: titleStyle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (seeTrends != null) ...[
                    const SizedBox(width: 8),
                    seeTrends,
                  ],
                  const SizedBox(width: 8),
                  yearChip,
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 188,
            child: BarChart(
              BarChartData(
                maxY: chartMaxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barTouchData: BarTouchData(
                  enabled: false,
                  handleBuiltInTouches: false,
                  touchTooltipData: BarTouchTooltipData(
                    tooltipPadding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 2,
                    ),
                    tooltipMargin: 4,
                    getTooltipColor: (_) => Colors.transparent,
                    tooltipBorder: BorderSide.none,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      if (groupIndex < 0 || groupIndex >= bars.length) {
                        return null;
                      }
                      final amount = bars[groupIndex].amountMajor;
                      if (amount <= 0) return null;
                      final isActive = bars[groupIndex].month == activeMonth;
                      return BarTooltipItem(
                        _compactBarLabel(amount),
                        TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          height: 1,
                          color: isActive
                              ? financeColors.brandPurple
                              : financeColors.onSurfaceVariant,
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
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= bars.length) {
                          return const SizedBox.shrink();
                        }
                        final isActive = bars[idx].month == activeMonth;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            bars[idx].label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isActive
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: isActive
                                  ? financeColors.brandPurple
                                  : financeColors.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < bars.length; i++)
                    BarChartGroupData(
                      x: i,
                      // Always paint the value label (no tap required).
                      showingTooltipIndicators: bars[i].amountMajor > 0
                          ? const [0]
                          : const [],
                      barRods: [
                        BarChartRodData(
                          toY: bars[i].amountMajor > 0
                              ? bars[i].amountMajor
                              : chartMaxY * 0.045,
                          width: 14,
                          borderRadius: BorderRadius.circular(10),
                          color: bars[i].month == activeMonth
                              ? financeColors.brandPurple
                              : financeColors.brandPurple.withValues(
                                  alpha: 0.16,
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

  /// Compact fixed labels so 12 months stay readable (e.g. `1.2k`, `850`).
  static String _compactBarLabel(double amount) {
    if (amount >= 1000000) {
      final value = amount / 1000000;
      return value >= 10 ? '${value.round()}M' : '${value.toStringAsFixed(1)}M';
    }
    if (amount >= 1000) {
      final value = amount / 1000;
      return value >= 10 ? '${value.round()}k' : '${value.toStringAsFixed(1)}k';
    }
    return amount >= 100
        ? amount.round().toString()
        : amount.toStringAsFixed(0);
  }
}
