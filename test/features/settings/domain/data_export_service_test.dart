import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/settings/domain/services/data_export_service.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  final service = DefaultDataExportService();

  final accounts = [
    Account(
      id: 'acc_1',
      name: 'Checking',
      type: AccountType.bankAccount,
      balance: Money.fromDecimalString('100.00'),
      createdAt: DateTime.utc(2026, 1, 1),
    ),
  ];
  const categories = [
    Category(
      id: 'cat_food',
      name: 'Food',
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFEA580C,
    ),
  ];
  final transactions = [
    TransactionEntity(
      id: 'tx_1',
      title: 'Coffee',
      type: TransactionType.expense,
      amount: Money.fromDecimalString('4.50'),
      accountId: 'acc_1',
      categoryId: 'cat_food',
      note: 'Morning',
      occurredAt: DateTime.utc(2026, 11, 1),
      createdAt: DateTime.utc(2026, 11, 1),
    ),
  ];

  test('buildCsv includes headers and sample row', () {
    final csv = service.buildCsv(
      transactions: transactions,
      accounts: accounts,
      categories: categories,
    );
    expect(csv, contains('date,title,type,amount,currency,account,category,note'));
    expect(csv, contains('Coffee'));
    expect(csv, contains('4.50'));
    expect(csv, contains('Checking'));
    expect(csv, contains('Food'));
  });

  test('buildPdfBytes returns non-empty bytes', () async {
    final result = await service.buildPdfBytes(
      transactions: transactions,
      accounts: accounts,
      categories: categories,
    );
    expect(result.isSuccess, isTrue);
    expect(result.dataOrNull, isNotEmpty);
  });

  test('exportCsvFile writes to override directory', () async {
    final dir = await Directory.systemTemp.createTemp('ispend_export_');
    addTearDown(() async {
      if (dir.existsSync()) await dir.delete(recursive: true);
    });
    final result = await service.exportCsvFile(
      transactions: transactions,
      accounts: accounts,
      categories: categories,
      overrideDirectory: dir,
    );
    expect(result.isSuccess, isTrue);
    expect(result.dataOrNull!.existsSync(), isTrue);
    expect(await result.dataOrNull!.readAsString(), contains('Coffee'));
  });
}
