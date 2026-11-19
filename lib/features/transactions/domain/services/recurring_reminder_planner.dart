/// Pure planner: when to fire an in-device reminder for a recurring due date.
class RecurringReminderPlanner {
  const RecurringReminderPlanner._();

  /// Reminds at 09:00 local on the due day (or immediately if that time passed
  /// and due is still today).
  static DateTime? reminderAtLocal({
    required DateTime nextOccurrenceLocal,
    required DateTime nowLocal,
  }) {
    final dueDay = DateTime(
      nextOccurrenceLocal.year,
      nextOccurrenceLocal.month,
      nextOccurrenceLocal.day,
    );
    final startOfToday = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    if (dueDay.isBefore(startOfToday)) return null;

    var at = DateTime(dueDay.year, dueDay.month, dueDay.day, 9);
    if (!at.isAfter(nowLocal)) {
      // Due today but 9am passed — nudge in 1 minute (best-effort).
      if (dueDay == startOfToday) {
        at = nowLocal.add(const Duration(minutes: 1));
      } else {
        return null;
      }
    }
    return at;
  }

  /// Stable notification id from template id hash.
  static int notificationIdFor(String templateId) {
    return templateId.hashCode & 0x7fffffff;
  }
}
