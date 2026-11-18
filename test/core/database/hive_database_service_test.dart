import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/database/hive_encryption_key_store.dart';

void main() {
  late Directory tempDir;
  late InMemoryHiveEncryptionKeyStore keyStore;
  late HiveDatabaseService dbService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ispend_hive_test_');
    keyStore = InMemoryHiveEncryptionKeyStore();
    dbService = HiveDatabaseService(keyStore);
    await dbService.init(testPath: tempDir.path);
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('initializes encrypted boxes and supports CRUD and clearAll', () async {
    expect(dbService.isInitialized, isTrue);
    expect(dbService.isEncryptedAtRest, isTrue);
    expect(dbService.accountsBox.isOpen, isTrue);
    expect(dbService.categoriesBox.isOpen, isTrue);
    expect(dbService.transactionsBox.isOpen, isTrue);
    expect(dbService.budgetsBox.isOpen, isTrue);
    expect(dbService.settingsBox.isOpen, isTrue);

    await dbService.accountsBox.put('acc_1', {
      'id': 'acc_1',
      'name': 'Main Wallet',
    });
    expect(dbService.accountsBox.get('acc_1')?['name'], 'Main Wallet');

    await dbService.clearAll();
    expect(dbService.accountsBox.isEmpty, isTrue);
  });

  test('reopens with same key and preserves encrypted data', () async {
    await dbService.accountsBox.put('acc_1', {
      'id': 'acc_1',
      'name': 'Encrypted Wallet',
    });
    await dbService.close();

    final reopened = HiveDatabaseService(keyStore);
    await reopened.init(testPath: tempDir.path);
    expect(reopened.accountsBox.get('acc_1')?['name'], 'Encrypted Wallet');
    await reopened.close();
  });

  test('migrates legacy plain boxes into encrypted boxes', () async {
    await dbService.close();

    // Simulate a pre-2E plain on-disk box in the same path.
    Hive.init(tempDir.path);
    final plain = await Hive.openBox<Map<dynamic, dynamic>>(
      HiveDatabaseService.accountsBoxName,
    );
    await plain.put('acc_legacy', {
      'id': 'acc_legacy',
      'name': 'Plain Checking',
    });
    await Hive.close();

    final migrated = HiveDatabaseService(InMemoryHiveEncryptionKeyStore());
    await migrated.init(testPath: tempDir.path);

    expect(migrated.isEncryptedAtRest, isTrue);
    expect(
      migrated.accountsBox.get('acc_legacy')?['name'],
      'Plain Checking',
    );

    await migrated.close();

    // Plain open of the migrated box should fail.
    Hive.init(tempDir.path);
    await expectLater(
      Hive.openBox<Map<dynamic, dynamic>>(HiveDatabaseService.accountsBoxName),
      throwsA(isA<Object>()),
    );
    await Hive.close();
  });
}
