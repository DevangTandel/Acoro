import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/database/hive_encryption_key_store.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/data/repositories/hive_account_repository.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/categories/data/repositories/hive_category_repository.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/services/adjustment_categories.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  late Directory tempDir;
  late HiveDatabaseService dbService;
  late HiveCategoryRepository categoryRepository;
  late HiveAccountRepository accountRepository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ispend_step3_repo_test_');
    dbService = HiveDatabaseService(InMemoryHiveEncryptionKeyStore());
    await dbService.init(testPath: tempDir.path);
    categoryRepository = HiveCategoryRepository(dbService);
    accountRepository = HiveAccountRepository(dbService);
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('HiveCategoryRepository', () {
    test('seeds default categories once when empty and supports custom categories', () async {
      final seedResult = await categoryRepository.seedDefaultCategoriesIfNeeded();
      expect(seedResult.isSuccess, isTrue);

      final initialCategories = await categoryRepository.getCategories();
      expect(
        initialCategories.dataOrNull?.length,
        HiveCategoryRepository.defaultCategories.length,
      );

      // Calling seed again should not duplicate categories
      await categoryRepository.seedDefaultCategoriesIfNeeded();
      final afterSecondSeed = await categoryRepository.getCategories();
      expect(
        afterSecondSeed.dataOrNull?.length,
        HiveCategoryRepository.defaultCategories.length,
      );

      // Save custom category
      const custom = Category(
        id: 'cat_coffee',
        name: 'Specialty Coffee',
        type: CategoryType.expense,
        iconKey: 'restaurant',
        colorValue: 0xFF78350F,
      );
      final saveRes = await categoryRepository.saveCategory(custom);
      expect(saveRes.isSuccess, isTrue);

      // Archive category
      final archiveRes = await categoryRepository.archiveCategory('cat_coffee');
      expect(archiveRes.isSuccess, isTrue);

      final activeList = await categoryRepository.getCategories();
      expect(activeList.dataOrNull?.any((c) => c.id == 'cat_coffee'), isFalse);
    });
  });

  group('Adjustment categories', () {
    test('are part of the defaults, one per type, both named Adjustment', () {
      final adjustments = HiveCategoryRepository.defaultCategories
          .where((c) => c.name == AdjustmentCategories.name)
          .toList();
      expect(adjustments.map((c) => c.id).toSet(), {
        AdjustmentCategories.incomeId,
        AdjustmentCategories.expenseId,
      });
      expect(
        adjustments.map((c) => c.type).toSet(),
        {CategoryType.income, CategoryType.expense},
      );
    });

    test('are added to an existing install without touching other records',
        () async {
      // Simulate a pre-"Adjustment" install: only a custom category exists.
      const custom = Category(
        id: 'cat_custom',
        name: 'Custom',
        type: CategoryType.expense,
        iconKey: 'category',
        colorValue: 0xFF000000,
      );
      await categoryRepository.saveCategory(custom);

      await categoryRepository.seedDefaultCategoriesIfNeeded();
      final ids = (await categoryRepository.getCategories())
          .dataOrNull!
          .map((c) => c.id)
          .toSet();
      expect(ids, contains('cat_custom'));
      expect(ids, contains(AdjustmentCategories.incomeId));
      expect(ids, contains(AdjustmentCategories.expenseId));

      // Seeding again must not duplicate or reset anything.
      await categoryRepository.seedDefaultCategoriesIfNeeded();
      final after = (await categoryRepository.getCategories()).dataOrNull!;
      expect(
        after.length,
        HiveCategoryRepository.defaultCategories.length + 1,
      );
    });
  });

  group('HiveAccountRepository & Credit Card Domain Logic', () {
    test('saves accounts, updates balances, and computes credit card metrics accurately', () async {
      final creditCard = Account(
        id: 'acc_amex',
        name: 'Amex Gold',
        type: AccountType.creditCard,
        balance: Money.fromDecimalString('-450.00'),
        creditLimit: Money.fromDecimalString('2000.00'),
        createdAt: DateTime.utc(2026, 10, 30),
      );

      final saveResult = await accountRepository.saveAccount(creditCard);
      expect(saveResult.isSuccess, isTrue);

      final fetched = (await accountRepository.getAccountById('acc_amex')).dataOrNull!;
      expect(fetched.availableCredit?.minorUnits, 155000); // $1,550.00
      expect(fetched.creditUtilizationRatio, closeTo(0.225, 0.0001)); // 22.5%

      // Update balance after paying $200
      final updatedResult = await accountRepository.updateAccountBalance(
        accountId: 'acc_amex',
        newBalance: Money.fromDecimalString('-250.00'),
      );
      expect(updatedResult.dataOrNull?.availableCredit?.minorUnits, 175000);
    });

    test('rejects empty account name or negative credit limit', () async {
      final invalidName = Account(
        id: 'acc_bad',
        name: '   ',
        type: AccountType.cash,
        balance: Money.zero(),
        createdAt: DateTime.utc(2026, 10, 30),
      );
      final res1 = await accountRepository.saveAccount(invalidName);
      expect(res1.isFailure, isTrue);

      final negativeLimit = Account(
        id: 'acc_bad_cc',
        name: 'Bad Card',
        type: AccountType.creditCard,
        balance: Money.zero(),
        creditLimit: Money.fromDecimalString('-500.00'),
        createdAt: DateTime.utc(2026, 10, 30),
      );
      final res2 = await accountRepository.saveAccount(negativeLimit);
      expect(res2.isFailure, isTrue);
    });

    test('permanently deletes account and cascade-deletes associated transactions', () async {
      final checking = Account(
        id: 'acc_to_delete',
        name: 'Old Checking',
        type: AccountType.bankAccount,
        balance: Money.fromDecimalString('500.00'),
        createdAt: DateTime.utc(2026, 10, 30),
      );
      await accountRepository.saveAccount(checking);

      // Seed a full transaction tied to acc_to_delete
      final sampleTx = TransactionEntity(
        id: 'tx_99',
        title: 'Sample Tx',
        type: TransactionType.expense,
        amount: Money.fromDecimalString('25.00'),
        accountId: 'acc_to_delete',
        categoryId: 'cat_food_dining',
        occurredAt: DateTime.utc(2026, 10, 30),
        createdAt: DateTime.utc(2026, 10, 30),
      );
      await dbService.transactionsBox.put('tx_99', sampleTx.toJson());
      expect(dbService.transactionsBox.containsKey('tx_99'), isTrue);

      final delRes = await accountRepository.deleteAccount('acc_to_delete');
      expect(delRes.isSuccess, isTrue);
      expect((await accountRepository.getAccountById('acc_to_delete')).isFailure, isTrue);
      expect(dbService.transactionsBox.containsKey('tx_99'), isFalse);
    });
  });
}
