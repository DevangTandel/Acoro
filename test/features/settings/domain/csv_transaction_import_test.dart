import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/settings/domain/services/csv_transaction_import.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  final accounts = [
    Account(
      id: 'acc_1',
      name: 'Checking',
      type: AccountType.bankAccount,
      balance: Money.fromDecimalString('100.00'),
      createdAt: DateTime.utc(2026, 1, 1),
    ),
  ];
  final categories = [
    const Category(
      id: 'cat_food',
      name: 'Food',
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFEA580C,
    ),
  ];

  test('parses export-shaped CSV rows', () {
    const csv =
        'date,title,type,amount,currency,account,category,note\n'
        '2026-11-01,Coffee,expense,4.50,USD,Checking,Food,Morning\n'
        '2026-11-02,Pay,income,1000.00,USD,Checking,,\n';

    final plan = CsvTransactionImport.parse(
      csv: csv,
      accounts: accounts,
      categories: categories,
      idFactory: () => 'tx_fixed',
    );

    expect(plan.okCount, 2);
    expect(plan.errorCount, 0);
    expect(plan.transactions.first.type, TransactionType.expense);
    expect(plan.transactions.first.amount.minorUnits, 450);
    expect(plan.transactions.first.categoryId, 'cat_food');
    expect(plan.transactions.last.type, TransactionType.income);
  });

  test('rejects unknown accounts and transfers', () {
    const csv =
        'date,title,type,amount,currency,account,category,note\n'
        '2026-11-01,X,expense,1.00,USD,Missing,Food,\n'
        '2026-11-01,Y,transfer,1.00,USD,Checking,Food,\n';

    final plan = CsvTransactionImport.parse(
      csv: csv,
      accounts: accounts,
      categories: categories,
    );
    expect(plan.okCount, 0);
    expect(plan.errorCount, 2);
  });
}
