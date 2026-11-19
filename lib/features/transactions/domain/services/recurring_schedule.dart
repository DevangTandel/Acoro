import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

/// Pure calendar helpers for recurring transactions (device-local months/days).
class RecurringSchedule {
  const RecurringSchedule._();

  /// Advances [fromUtc] by one [frequency] step using the device local calendar.
  static DateTime nextOccurrenceUtc(
    DateTime fromUtc,
    RecurrenceFrequency frequency,
  ) {
    final local = fromUtc.toLocal();
    switch (frequency) {
      case RecurrenceFrequency.daily:
        return DateTime(
          local.year,
          local.month,
          local.day + 1,
          local.hour,
          local.minute,
          local.second,
          local.millisecond,
        ).toUtc();
      case RecurrenceFrequency.weekly:
        return DateTime(
          local.year,
          local.month,
          local.day + 7,
          local.hour,
          local.minute,
          local.second,
          local.millisecond,
        ).toUtc();
      case RecurrenceFrequency.monthly:
        return _addMonthsClamped(local, 1).toUtc();
    }
  }

  /// Occurrences strictly after [lastOccurredUtc] with local date ≤ [throughLocal]'s date.
  static List<DateTime> dueOccurrenceDatesUtc({
    required DateTime lastOccurredUtc,
    required RecurrenceFrequency frequency,
    required DateTime throughLocal,
    int maxCount = 36,
  }) {
    final endLocal = DateTime(
      throughLocal.year,
      throughLocal.month,
      throughLocal.day,
      23,
      59,
      59,
      999,
    );
    final due = <DateTime>[];
    var cursor = lastOccurredUtc;
    while (due.length < maxCount) {
      final next = nextOccurrenceUtc(cursor, frequency);
      if (next.toLocal().isAfter(endLocal)) break;
      due.add(next);
      cursor = next;
    }
    return due;
  }

  /// Next occurrence after [lastOccurredUtc] (may be in the future).
  static DateTime upcomingAfter(
    DateTime lastOccurredUtc,
    RecurrenceFrequency frequency,
  ) =>
      nextOccurrenceUtc(lastOccurredUtc, frequency);

  static DateTime _addMonthsClamped(DateTime local, int months) {
    final monthIndex = local.month - 1 + months;
    final year = local.year + monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = local.day > lastDay ? lastDay : local.day;
    return DateTime(
      year,
      month,
      day,
      local.hour,
      local.minute,
      local.second,
      local.millisecond,
    );
  }
}
