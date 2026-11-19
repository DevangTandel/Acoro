import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/services/recurring_schedule.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:ispend/core/domain/money.dart';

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
  });
}
