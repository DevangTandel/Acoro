import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:ispend/features/transactions/domain/services/recurring_transaction_materializer.dart';
import 'package:mocktail/mocktail.dart';

class _MockTxRepo extends Mock implements TransactionRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      TransactionEntity(
        id: 'fallback',
        title: 'x',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1.00'),
        accountId: 'a1',
        occurredAt: DateTime.utc(2026, 1, 1),
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    );
  });

  test('materializeDue creates missing weekly occurrences', () async {
    final repo = _MockTxRepo();
    final template = TransactionEntity(
      id: 'tx_template',
      title: 'Gym',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('40.00'),
      accountId: 'a1',
      categoryId: 'c1',
      isRecurring: true,
      recurrenceFrequency: RecurrenceFrequency.weekly,
      occurredAt: DateTime(2026, 11, 1, 8).toUtc(),
      createdAt: DateTime(2026, 11, 1).toUtc(),
    );

    final created = <TransactionEntity>[];
    when(
      () => repo.getTransactions(),
    ).thenAnswer((_) async => Result.success([template, ...created]));
    when(() => repo.createTransaction(any())).thenAnswer((invocation) async {
      final tx = invocation.positionalArguments.first as TransactionEntity;
      created.add(tx);
      return Result.success(tx);
    });

    final count = await RecurringTransactionMaterializer(
      repo,
    ).materializeDue(nowLocal: DateTime(2026, 11, 19, 12));

    expect(count, 2);
    expect(created.every((t) => t.recurringOfId == template.id), isTrue);
    expect(created.every((t) => !t.isRecurring), isTrue);
  });

  test('materializeDue continues from the latest posted instance', () async {
    final repo = _MockTxRepo();
    final template = TransactionEntity(
      id: 'tx_template',
      title: 'Gym',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('40.00'),
      accountId: 'a1',
      isRecurring: true,
      recurrenceFrequency: RecurrenceFrequency.weekly,
      occurredAt: DateTime(2026, 11, 1, 8).toUtc(),
      createdAt: DateTime(2026, 11, 1).toUtc(),
    );
    final posted = TransactionEntity(
      id: 'tx_posted',
      title: 'Gym',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('40.00'),
      accountId: 'a1',
      recurringOfId: template.id,
      occurredAt: DateTime(2026, 11, 8, 8).toUtc(),
      createdAt: DateTime(2026, 11, 8).toUtc(),
    );

    when(
      () => repo.getTransactions(),
    ).thenAnswer((_) async => Result.success([template, posted]));
    when(() => repo.createTransaction(any())).thenAnswer((invocation) async {
      final tx = invocation.positionalArguments.first as TransactionEntity;
      return Result.success(tx);
    });

    final count = await RecurringTransactionMaterializer(
      repo,
    ).materializeDue(nowLocal: DateTime(2026, 11, 19, 12));

    expect(count, 1);
    final created =
        verify(() => repo.createTransaction(captureAny())).captured.single
            as TransactionEntity;
    expect(created.occurredAt.toLocal().day, 15);
    expect(created.recurringOfId, template.id);
  });
}
