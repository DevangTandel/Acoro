import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:ispend/features/transactions/domain/services/transaction_ai_insight.dart';

void main() {
  const category = Category(
    id: 'cat_food',
    name: 'Starbucks',
    type: CategoryType.expense,
    colorValue: 0xFF006C49,
    iconKey: 'restaurant',
  );

  TransactionEntity tx({
    required String id,
    required String title,
    required String amount,
    DateTime? occurredAt,
  }) {
    return TransactionEntity(
      id: id,
      title: title,
      type: TransactionType.expense,
      amount: Money.fromDecimalString(amount),
      accountId: 'acc_1',
      categoryId: category.id,
      occurredAt: occurredAt ?? DateTime.utc(2026, 11, 4),
      createdAt: DateTime.utc(2026, 11, 4),
    );
  }

  test('returns null when fewer than 2 peers exist', () {
    final current = tx(id: 'tx_1', title: 'Starbucks', amount: '12.00');
    final insight = TransactionAiInsight.forTransaction(
      transaction: current,
      allTransactions: [current],
      categoriesById: {category.id: category},
    );
    expect(insight, isNull);
  });

  test('describes percent difference vs same-title peers this month', () {
    final current = tx(id: 'tx_1', title: 'Starbucks', amount: '11.20');
    final peers = [
      current,
      tx(id: 'tx_2', title: 'Starbucks', amount: '10.00'),
      tx(id: 'tx_3', title: 'Starbucks', amount: '10.00'),
    ];
    final insight = TransactionAiInsight.forTransaction(
      transaction: current,
      allTransactions: peers,
      categoriesById: {category.id: category},
    );
    expect(insight, contains('12% higher'));
    expect(insight, contains('Starbucks'));
  });

  test('round-trips new transaction metadata fields in JSON', () {
    final original = TransactionEntity(
      id: 'tx_meta',
      title: 'Coffee',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('5.00'),
      accountId: 'acc_1',
      categoryId: 'cat_food',
      tags: const ['cafe', 'morning'],
      receiptPath: '/tmp/receipt.pdf',
      isRecurring: true,
      recurrenceFrequency: RecurrenceFrequency.weekly,
      occurredAt: DateTime.utc(2026, 11, 4),
      createdAt: DateTime.utc(2026, 11, 4),
    );
    final restored = TransactionEntity.fromJson(original.toJson());
    expect(restored.tags, ['cafe', 'morning']);
    expect(restored.receiptPath, '/tmp/receipt.pdf');
    expect(restored.isRecurring, isTrue);
    expect(restored.recurrenceFrequency, RecurrenceFrequency.weekly);
  });

  test('deserializes legacy JSON without new keys using defaults', () {
    final restored = TransactionEntity.fromJson({
      'id': 'tx_legacy',
      'title': 'Old',
      'type': 'expense',
      'amount': {'minorUnits': 100, 'currencyCode': 'USD', 'decimalDigits': 2},
      'accountId': 'acc_1',
      'occurredAt': '2026-11-04T00:00:00.000Z',
      'createdAt': '2026-11-04T00:00:00.000Z',
    });
    expect(restored.tags, isEmpty);
    expect(restored.receiptPath, isNull);
    expect(restored.isRecurring, isFalse);
    expect(restored.recurrenceFrequency, isNull);
  });
}
