import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Horizontal week strip: month header + day letter/number columns.
/// Selected day uses a coral rounded pill with a white underline dot.
class HorizontalWeekCalendarStrip extends StatelessWidget {
  const HorizontalWeekCalendarStrip({
    required this.selectedDate,
    this.onDateSelected,
    this.onPreviousMonth,
    this.onNextMonth,
    super.key,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime>? onDateSelected;
  final VoidCallback? onPreviousMonth;
  final VoidCallback? onNextMonth;

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final monthYearLabel = DateFormat('MMMM yyyy').format(selectedDate);

    final weekday = selectedDate.weekday; // 1 (Mon) .. 7 (Sun)
    final monday = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    ).subtract(Duration(days: weekday - 1));
    final weekDays = List<DateTime>.generate(
      7,
      (index) => DateTime(monday.year, monday.month, monday.day + index),
    );
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      key: const Key('week_calendar_strip'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: financeColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                key: const Key('week_strip_prev_month'),
                borderRadius: BorderRadius.circular(8),
                onTap: onPreviousMonth,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.chevron_left, size: 20),
                ),
              ),
              Text(
                monthYearLabel,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: financeColors.onSurface,
                ),
              ),
              InkWell(
                key: const Key('week_strip_next_month'),
                borderRadius: BorderRadius.circular(8),
                onTap: onNextMonth,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.chevron_right, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < 7; i++)
                _DayColumnPill(
                  dayLetter: dayLetters[i],
                  dayNumber: weekDays[i].day,
                  isSelected: isSameDay(weekDays[i], selectedDate),
                  brandCoral: financeColors.brandCoral,
                  mutedText: financeColors.onSurfaceVariant,
                  onTap: () => onDateSelected?.call(weekDays[i]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayColumnPill extends StatelessWidget {
  const _DayColumnPill({
    required this.dayLetter,
    required this.dayNumber,
    required this.isSelected,
    required this.brandCoral,
    required this.mutedText,
    required this.onTap,
  });

  final String dayLetter;
  final int dayNumber;
  final bool isSelected;
  final Color brandCoral;
  final Color mutedText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            dayLetter,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 36,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? brandCoral : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              boxShadow: isSelected ? AppShadows.coralFab(brandCoral) : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$dayNumber',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF18181B),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white
                        : mutedText.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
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
