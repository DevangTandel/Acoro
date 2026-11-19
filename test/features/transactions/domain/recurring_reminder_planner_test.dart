import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/features/transactions/domain/services/recurring_reminder_planner.dart';

void main() {
  test('reminderAtLocal is 9am on due day when still in the future', () {
    final at = RecurringReminderPlanner.reminderAtLocal(
      nextOccurrenceLocal: DateTime(2026, 11, 20, 15),
      nowLocal: DateTime(2026, 11, 19, 12),
    );
    expect(at, DateTime(2026, 11, 20, 9));
  });

  test('reminderAtLocal is null for past due days', () {
    final at = RecurringReminderPlanner.reminderAtLocal(
      nextOccurrenceLocal: DateTime(2026, 11, 18, 15),
      nowLocal: DateTime(2026, 11, 19, 12),
    );
    expect(at, isNull);
  });
}
