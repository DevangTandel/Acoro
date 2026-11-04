import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/settings/data/repositories/hive_settings_repository.dart';
import 'package:ispend/features/settings/domain/services/local_backup_service.dart';

void main() {
  late Directory tempDir;
  late HiveDatabaseService dbService;
  late HiveSettingsRepository settingsRepo;
  late HiveLocalBackupService backupService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ispend_backup_');
    dbService = HiveDatabaseService();
    await dbService.init(testPath: tempDir.path);
    settingsRepo = HiveSettingsRepository(dbService);
    await settingsRepo.seedDefaultsIfNeeded();
    backupService = HiveLocalBackupService(dbService, settingsRepo);
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('createBackup encrypts and restoreBackup round-trips accounts', () async {
    final account = Account(
      id: 'acc_1',
      name: 'Checking',
      type: AccountType.bankAccount,
      balance: Money.fromDecimalString('250.00'),
      createdAt: DateTime.utc(2026, 1, 1),
    );
    await dbService.accountsBox.put(account.id, account.toJson());

    final backupDir = Directory('${tempDir.path}/out')..createSync();
    final create = await backupService.createBackup(overrideDirectory: backupDir);
    expect(create.isSuccess, isTrue);
    expect(create.dataOrNull!.existsSync(), isTrue);

    await dbService.accountsBox.clear();
    expect(dbService.accountsBox.isEmpty, isTrue);

    final restore = await backupService.restoreBackup(create.dataOrNull!);
    expect(restore.isSuccess, isTrue);
    expect(dbService.accountsBox.get('acc_1')?['name'], 'Checking');
  });

  test('restoreBackup fails on invalid file', () async {
    final bad = File('${tempDir.path}/bad.ispendbak')
      ..writeAsStringSync('not-json');
    final result = await backupService.restoreBackup(bad);
    expect(result.isFailure, isTrue);
  });
}
