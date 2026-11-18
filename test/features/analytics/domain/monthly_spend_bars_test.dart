import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/analytics/domain/services/dashboard_metrics_calculator.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  test('monthlyExpenseBars aggregates expenses by month for a year', () {
    final txs = [
      TransactionEntity(
        id: '1',
        title: 'Rent',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('1000'),
        accountId: 'a1',
        occurredAt: DateTime.utc(2026, 3, 2),
        createdAt: DateTime.utc(2026, 3, 2),
      ),
      TransactionEntity(
        id: '2',
        title: 'Coffee',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('50'),
        accountId: 'a1',
        occurredAt: DateTime.utc(2026, 3, 10),
        createdAt: DateTime.utc(2026, 3, 10),
      ),
      TransactionEntity(
        id: '3',
        title: 'Salary',
        type: TransactionType.income,
        amount: Money.fromDecimalString('5000'),
        accountId: 'a1',
        occurredAt: DateTime.utc(2026, 3, 1),
        createdAt: DateTime.utc(2026, 3, 1),
      ),
      TransactionEntity(
        id: '4',
        title: 'Old',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('200'),
        accountId: 'a1',
        occurredAt: DateTime.utc(2025, 3, 1),
        createdAt: DateTime.utc(2025, 3, 1),
      ),
    ];

    final bars = DashboardMetricsCalculator.monthlyExpenseBars(
      transactions: txs,
      year: 2026,
    );

    expect(bars.length, 12);
    expect(bars[2].label, 'Mar');
    expect(bars[2].amountMajor, 1050);
    expect(bars[0].amountMajor, 0);
  });
}
