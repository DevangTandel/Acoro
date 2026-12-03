import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/services/recurring_schedule.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';

void main() {
  group('RecurringSchedule', () {
    test('monthly clamps Jan 31 to Feb last day', () {
      final from = DateTime(2026, 1, 31, 9).toUtc();
      final next = RecurringSchedule.nextOccurrenceUtc(
        from,
        RecurrenceFrequency.monthly,
      );
      final local = next.toLocal();
      expect(local.month, 2);
      expect(local.day, lessThanOrEqualTo(28));
    });

    test('dueOccurrenceDatesUtc fills weekly gaps through today', () {
      final last = DateTime(2026, 11, 1, 10).toUtc();
      final through = DateTime(2026, 11, 19);
      final due = RecurringSchedule.dueOccurrenceDatesUtc(
        lastOccurredUtc: last,
        frequency: RecurrenceFrequency.weekly,
        throughLocal: through,
      );
      expect(due.length, 2); // Nov 8, Nov 15
      expect(due.first.toLocal().day, 8);
      expect(due.last.toLocal().day, 15);
    });
  });

  group('upcomingRecurringBills', () {
    test('lists next occurrence within window', () {
      final template = TransactionEntity(
        id: 'tx_rent',
        title: 'Rent',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1200.00'),
        accountId: 'a1',
        categoryId: 'c1',
        isRecurring: true,
        recurrenceFrequency: RecurrenceFrequency.monthly,
        occurredAt: DateTime(2026, 10, 1, 9).toUtc(),
        createdAt: DateTime(2026, 10, 1).toUtc(),
      );
      final bills = upcomingRecurringBills(
        transactions: [template],
        nowLocal: DateTime(2026, 10, 28),
        withinDays: 7,
      );
      expect(bills, hasLength(1));
      expect(bills.first.template.id, 'tx_rent');
      expect(bills.first.nextOccurredAt.toLocal().month, 11);
      expect(bills.first.nextOccurredAt.toLocal().day, 1);
    });

    test('overdueWithinDays includes unposted past-due occurrences', () {
      final template = TransactionEntity(
        id: 'tx_rent',
        title: 'Rent',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1200.00'),
        accountId: 'a1',
        isRecurring: true,
        recurrenceFrequency: RecurrenceFrequency.monthly,
        occurredAt: DateTime(2026, 10, 1, 9).toUtc(),
        createdAt: DateTime(2026, 10, 1).toUtc(),
      );
      final now = DateTime(2026, 11, 3); // Nov 1 was due 2 days ago

      expect(
        upcomingRecurringBills(transactions: [template], nowLocal: now),
        isEmpty,
        reason: 'default behavior never looks back',
      );
      final overdue = upcomingRecurringBills(
        transactions: [template],
        nowLocal: now,
        overdueWithinDays: 7,
      );
      expect(overdue, hasLength(1));
      expect(overdue.first.nextOccurredAt.toLocal().day, 1);
      expect(
        upcomingRecurringBills(
          transactions: [template],
          nowLocal: now,
          overdueWithinDays: 1,
        ),
        isEmpty,
        reason: 'lookback is bounded',
      );
    });

    test('uses the latest instance instead of the template date', () {
      final template = TransactionEntity(
        id: 'tx_rent',
        title: 'Rent',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1200.00'),
        accountId: 'a1',
        isRecurring: true,
        recurrenceFrequency: RecurrenceFrequency.monthly,
        occurredAt: DateTime(2026, 10, 1, 9).toUtc(),
        createdAt: DateTime(2026, 10, 1).toUtc(),
      );
      final posted = TransactionEntity(
        id: 'tx_rent_nov',
        title: 'Rent',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1200.00'),
        accountId: 'a1',
        recurringOfId: template.id,
        occurredAt: DateTime(2026, 11, 1, 9).toUtc(),
        createdAt: DateTime(2026, 11, 1).toUtc(),
      );

      final bills = upcomingRecurringBills(
        transactions: [posted, template],
        nowLocal: DateTime(2026, 11, 28),
        withinDays: 7,
      );

      expect(bills, hasLength(1));
      expect(bills.single.nextOccurredAt.toLocal().month, 12);
      expect(bills.single.nextOccurredAt.toLocal().day, 1);
    });
  });
}
