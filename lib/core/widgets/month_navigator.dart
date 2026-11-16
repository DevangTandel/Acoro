import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Month-only navigator (`< April 2024 >`) without day columns.
class MonthNavigator extends StatelessWidget {
  const MonthNavigator({
    required this.selectedMonth,
    required this.onPreviousMonth,
    required this.onNextMonth,
    super.key,
  });

  final DateTime selectedMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final label = DateFormat('MMMM yyyy').format(selectedMonth);

    return Container(
      key: const Key('month_navigator'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: financeColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('month_navigator_previous'),
            tooltip: 'Previous month',
            visualDensity: VisualDensity.compact,
            onPressed: onPreviousMonth,
            icon: const Icon(Icons.chevron_left, size: 22),
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: financeColors.onSurface,
              ),
            ),
          ),
          IconButton(
            key: const Key('month_navigator_next'),
            tooltip: 'Next month',
            visualDensity: VisualDensity.compact,
            onPressed: onNextMonth,
            icon: const Icon(Icons.chevron_right, size: 22),
          ),
        ],
      ),
    );
  }
}
