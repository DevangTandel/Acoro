import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/database/hive_encryption_key_store.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/budgets/data/repositories/hive_budget_repository.dart';
import 'package:ispend/features/budgets/domain/entities/budget_entity.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:ispend/features/budgets/presentation/cubit/budget_state.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  late Directory tempDir;
  late HiveDatabaseService dbService;
  late HiveBudgetRepository budgetRepository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ispend_step5_budget_test_');
    dbService = HiveDatabaseService(InMemoryHiveEncryptionKeyStore());
    await dbService.init(testPath: tempDir.path);
    budgetRepository = HiveBudgetRepository(dbService);
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('BudgetEntity & BudgetProgress Alert Thresholds', () {
    test('accurately classifies Safe (<80%), Warning (80%..99%), and Exceeded (>=100%)', () {
      final budget = BudgetEntity.createId(
        year: 2026,
        month: 10,
        categoryId: 'cat_food_dining',
        limitAmount: Money.fromDecimalString('500.00'),
      );

      final safeProgress = BudgetProgress(
        budget: budget,
        spentAmount: Money.fromDecimalString('350.00'), // 70%
      );
      expect(safeProgress.alertLevel, BudgetAlertLevel.safe);
      expect(safeProgress.remainingAmount.minorUnits, 15000);

      final warningProgress = BudgetProgress(
        budget: budget,
        spentAmount: Money.fromDecimalString('425.00'), // 85%
      );
      expect(warningProgress.alertLevel, BudgetAlertLevel.warning);

      final exceededProgress = BudgetProgress(
        budget: budget,
        spentAmount: Money.fromDecimalString('520.00'), // 104%
      );
      expect(exceededProgress.alertLevel, BudgetAlertLevel.exceeded);
      expect(exceededProgress.remainingAmount.minorUnits, -2000);
    });
  });

  group('HiveBudgetRepository & BudgetCubit', () {
    blocTest<BudgetCubit, BudgetState>(
      'upserts monthly category budget and computes real-time progress against transactions',
      build: () => BudgetCubit(budgetRepository),
      act: (cubit) async {
        await cubit.initialize(year: 2026, month: 10);
        await Future<void>.delayed(Duration.zero);
        await cubit.upsertBudget(
          categoryId: 'cat_food_dining',
          limitAmount: Money.fromDecimalString('400.00'),
        );
        await Future<void>.delayed(Duration.zero);
      },
      verify: (cubit) {
        expect(cubit.state.budgets.length, 1);
        expect(cubit.state.totalMonthlyBudgetLimit().minorUnits, 40000);

        final sampleTransactions = [
          TransactionEntity(
            id: 'tx_1',
            title: 'Dinner',
            type: TransactionType.expense,
            amount: Money.fromDecimalString('340.00'), // 85% of $400
            accountId: 'acc_1',
            categoryId: 'cat_food_dining',
            occurredAt: DateTime.utc(2026, 10, 14),
            createdAt: DateTime.utc(2026, 10, 14),
          ),
        ];

        final progress = cubit.state.computeProgress(sampleTransactions);
        expect(progress.first.alertLevel, BudgetAlertLevel.warning);
        expect(progress.first.utilizationRatio, closeTo(0.85, 0.001));
      },
    );

    blocTest<BudgetCubit, BudgetState>(
      'copyCurrentMonthToNext rolls limits forward and skips existing',
      build: () => BudgetCubit(budgetRepository),
      act: (cubit) async {
        await cubit.initialize(year: 2026, month: 10);
        await Future<void>.delayed(Duration.zero);
        await cubit.upsertBudget(
          categoryId: 'cat_food',
          limitAmount: Money.fromDecimalString('300.00'),
        );
        await cubit.upsertBudget(
          categoryId: 'cat_rent',
          limitAmount: Money.fromDecimalString('1200.00'),
        );
        await Future<void>.delayed(Duration.zero);

        // Seed one Nov budget so food is skipped on copy.
        await budgetRepository.saveBudget(
          BudgetEntity.createId(
            year: 2026,
            month: 11,
            categoryId: 'cat_food',
            limitAmount: Money.fromDecimalString('50.00'),
          ),
        );

        final copied = await cubit.copyCurrentMonthToNext();
        expect(copied, 1);

        await cubit.changeMonth(year: 2026, month: 11);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (cubit) {
        expect(cubit.state.year, 2026);
        expect(cubit.state.month, 11);
        expect(cubit.state.budgets.length, 2);
        final food = cubit.state.budgets.firstWhere((b) => b.categoryId == 'cat_food');
        final rent = cubit.state.budgets.firstWhere((b) => b.categoryId == 'cat_rent');
        expect(food.limitAmount.minorUnits, 5000); // existing not overwritten
        expect(rent.limitAmount.minorUnits, 120000);
      },
    );

    blocTest<BudgetCubit, BudgetState>(
      'copyPreviousMonthIntoCurrent fills an empty month',
      build: () => BudgetCubit(budgetRepository),
      act: (cubit) async {
        await cubit.initialize(year: 2026, month: 10);
        await Future<void>.delayed(Duration.zero);
        await cubit.upsertBudget(
          categoryId: 'cat_food',
          limitAmount: Money.fromDecimalString('220.00'),
        );
        await Future<void>.delayed(Duration.zero);

        await cubit.changeMonth(year: 2026, month: 11);
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state.budgets, isEmpty);

        final copied = await cubit.copyPreviousMonthIntoCurrent();
        expect(copied, 1);
        await Future<void>.delayed(Duration.zero);
      },
      verify: (cubit) {
        expect(cubit.state.budgets.single.categoryId, 'cat_food');
        expect(cubit.state.budgets.single.limitAmount.minorUnits, 22000);
      },
    );
  });
}
