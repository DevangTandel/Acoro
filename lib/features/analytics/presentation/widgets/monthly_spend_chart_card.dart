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
    super.key,
  });

  final List<TransactionEntity> transactions;
  final String? primaryCurrencyCode;
  final DateTime? referenceDate;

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
    final now = (widget.referenceDate ?? DateTime.now()).toUtc();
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
    final chartMaxY = maxY > 0 ? maxY * 1.15 : 100.0;

    final activeMonth = _selectedYear == now.year ? now.month : null;

    return SurfaceCard(
      key: const Key('monthly_spend_chart_card'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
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
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: financeColors.brandCoral,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                    boxShadow: AppShadows.coralFab(financeColors.brandCoral),
                  ),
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
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              );

              if (constraints.maxWidth < 220) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Analytics',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: financeColors.onSurface,
                      ),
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
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: financeColors.onSurface,
                      ),
                    ),
                  ),
                  yearChip,
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 168,
            child: BarChart(
              BarChartData(
                maxY: chartMaxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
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
                              fontWeight:
                                  isActive ? FontWeight.w800 : FontWeight.w500,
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
}
