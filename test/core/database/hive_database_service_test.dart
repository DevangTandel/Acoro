import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/database/hive_database_service.dart';

void main() {
  late Directory tempDir;
  late HiveDatabaseService dbService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ispend_hive_test_');
    dbService = HiveDatabaseService();
    await dbService.init(testPath: tempDir.path);
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('initializes all core finance boxes and supports CRUD and clearAll', () async {
    expect(dbService.isInitialized, isTrue);
    expect(dbService.accountsBox.isOpen, isTrue);
    expect(dbService.categoriesBox.isOpen, isTrue);
    expect(dbService.transactionsBox.isOpen, isTrue);
    expect(dbService.budgetsBox.isOpen, isTrue);
    expect(dbService.settingsBox.isOpen, isTrue);

    await dbService.accountsBox.put('acc_1', {'id': 'acc_1', 'name': 'Main Wallet'});
    expect(dbService.accountsBox.get('acc_1')?['name'], 'Main Wallet');

    await dbService.clearAll();
    expect(dbService.accountsBox.isEmpty, isTrue);
  });
}
