import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/services/accounts_month_metrics.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  test('monthlyNetCashflow uses primary currency current local month only', () {
    final ref = DateTime(2026, 11, 15);
    final txs = [
      TransactionEntity(
        id: 'tx_usd_income',
        title: 'Pay',
        type: TransactionType.income,
        amount: Money.fromDecimalString('100.00', currencyCode: 'USD'),
        accountId: 'a1',
        categoryId: 'c1',
        occurredAt: DateTime(2026, 11, 2).toUtc(),
        createdAt: DateTime(2026, 11, 2).toUtc(),
      ),
      TransactionEntity(
        id: 'tx_usd_expense',
        title: 'Food',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('40.00', currencyCode: 'USD'),
        accountId: 'a1',
        categoryId: 'c1',
        occurredAt: DateTime(2026, 11, 3).toUtc(),
        createdAt: DateTime(2026, 11, 3).toUtc(),
      ),
      TransactionEntity(
        id: 'tx_eur',
        title: 'Euro',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('50.00', currencyCode: 'EUR'),
        accountId: 'a2',
        categoryId: 'c1',
        occurredAt: DateTime(2026, 11, 4).toUtc(),
        createdAt: DateTime(2026, 11, 4).toUtc(),
      ),
      TransactionEntity(
        id: 'tx_oct',
        title: 'Old',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('10.00', currencyCode: 'USD'),
        accountId: 'a1',
        categoryId: 'c1',
        occurredAt: DateTime(2026, 10, 20).toUtc(),
        createdAt: DateTime(2026, 10, 20).toUtc(),
      ),
    ];

    final net = AccountsMonthMetrics.monthlyNetCashflow(
      transactions: txs,
      primaryCurrencyCode: 'USD',
      referenceDate: ref,
    );
    // 100 - 40 = 60 USD; EUR and October ignored.
    expect(net.minorUnits, 6000);
    expect(net.currencyCode, 'USD');
  });
}
