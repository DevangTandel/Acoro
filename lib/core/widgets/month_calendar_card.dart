import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Simple month navigator: label + chevrons. No day grid.
class MonthCalendarCard extends StatelessWidget {
  const MonthCalendarCard({
    required this.selectedDate,
    this.onPreviousMonth,
    this.onNextMonth,
    super.key,
  });

  final DateTime selectedDate;
  final VoidCallback? onPreviousMonth;
  final VoidCallback? onNextMonth;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final monthYearLabel = DateFormat('MMMM yyyy').format(selectedDate);

    return Container(
      key: const Key('month_calendar_card'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: financeColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Row(
        children: [
          InkWell(
            key: const Key('month_cal_prev'),
            borderRadius: BorderRadius.circular(8),
            onTap: onPreviousMonth,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.chevron_left, size: 22),
            ),
          ),
          Expanded(
            child: Text(
              monthYearLabel,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: financeColors.onSurface,
              ),
            ),
          ),
          InkWell(
            key: const Key('month_cal_next'),
            borderRadius: BorderRadius.circular(8),
            onTap: onNextMonth,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.chevron_right, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}
