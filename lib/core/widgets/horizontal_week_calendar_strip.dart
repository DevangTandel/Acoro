import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ispend/core/theme/app_theme.dart';

/// Horizontal week/month calendar strip matching Screens 2 & 3:
/// `< April 2022 >` header + `M T W T F S S` day columns with a vertical
/// Coral Orange pill highlighting the active day.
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

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final monthYearLabel = DateFormat('MMMM yyyy').format(selectedDate);

    // Compute the Monday of the selectedDate's week
    final weekday = selectedDate.weekday; // 1 (Mon) .. 7 (Sun)
    final monday = selectedDate.subtract(Duration(days: weekday - 1));
    final weekDays = List<DateTime>.generate(
      7,
      (index) => monday.add(Duration(days: index)),
    );
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: financeColors.softSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onPreviousMonth,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.chevron_left, size: 20),
                ),
              ),
              Text(
                monthYearLabel,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              InkWell(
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
                  isSelected: weekDays[i].day == selectedDate.day &&
                      weekDays[i].month == selectedDate.month,
                  brandCoral: financeColors.brandCoral,
                  mutedText: financeColors.mutedText,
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
          Container(
            width: 34,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? brandCoral : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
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
                        : mutedText.withValues(alpha: 0.4),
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
