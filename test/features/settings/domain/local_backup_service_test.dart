import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/database/hive_encryption_key_store.dart';
import 'package:ispend/core/domain/money.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/settings/data/repositories/hive_settings_repository.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/services/local_backup_service.dart';
import 'package:pointycastle/export.dart';

Future<File> _writeV2Envelope({
  required Directory directory,
  required String passphrase,
  required Map<String, dynamic> snapshot,
}) async {
  final salt = Uint8List.fromList(List<int>.generate(16, (i) => i + 1));
  final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
    ..init(
      Pbkdf2Parameters(salt, HiveLocalBackupService.pbkdf2Iterations, 32),
    );
  final keyBytes =
      derivator.process(Uint8List.fromList(utf8.encode(passphrase)));
  final key = enc.Key(keyBytes);
  final iv = enc.IV.fromSecureRandom(16);
  final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
  final encrypted = encrypter.encryptBytes(
    utf8.encode(jsonEncode(snapshot)),
    iv: iv,
  );
  final file = File('${directory.path}/crafted.ispendbak');
  await file.writeAsString(
    jsonEncode({
      'v': 2,
      'kdf': HiveLocalBackupService.kdfPbkdf2Sha256,
      'iterations': HiveLocalBackupService.pbkdf2Iterations,
      'salt': base64Encode(salt),
      'iv': base64Encode(iv.bytes),
      'data': encrypted.base64,
    }),
  );
  return file;
}

void main() {
  late Directory tempDir;
  late HiveDatabaseService dbService;
  late HiveSettingsRepository settingsRepo;
  late HiveLocalBackupService backupService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ispend_backup_');
    dbService = HiveDatabaseService(InMemoryHiveEncryptionKeyStore());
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

  test(
    'createBackup encrypts with passphrase and restoreBackup round-trips',
    () async {
      final account = Account(
        id: 'acc_1',
        name: 'Checking',
        type: AccountType.bankAccount,
        balance: Money.fromDecimalString('250.00'),
        createdAt: DateTime.utc(2026, 1, 1),
      );
      await dbService.accountsBox.put(account.id, account.toJson());
      await settingsRepo.saveSettings(
        AppSettings.defaults.copyWith(backupSecretHex: 'legacy-secret'),
      );

      final backupDir = Directory('${tempDir.path}/out')..createSync();
      const passphrase = 'portable-pass';
      final create = await backupService.createBackup(
        passphrase: passphrase,
        overrideDirectory: backupDir,
      );
      expect(create.isSuccess, isTrue);
      expect(create.dataOrNull!.existsSync(), isTrue);

      final envelope =
          jsonDecode(create.dataOrNull!.readAsStringSync())
              as Map<String, dynamic>;
      expect(envelope['v'], 2);
      expect(envelope['kdf'], 'pbkdf2-sha256');
      expect(envelope['salt'], isA<String>());
      expect(envelope['iterations'], 100000);

      final afterCreate = (await settingsRepo.getSettings()).dataOrNull!;
      expect(afterCreate.lastBackupAt, isNotNull);
      expect(afterCreate.backupSecretHex, 'legacy-secret');

      await dbService.accountsBox.clear();
      expect(dbService.accountsBox.isEmpty, isTrue);

      final restore = await backupService.restoreBackup(
        create.dataOrNull!,
        passphrase: passphrase,
        overrideDirectory: backupDir,
      );
      expect(restore.isSuccess, isTrue);
      expect(dbService.accountsBox.get('acc_1')?['name'], 'Checking');

      final settings = (await settingsRepo.getSettings()).dataOrNull!;
      expect(settings.backupSecretHex, isNull);
    },
  );

  test('restoreBackup fails on wrong passphrase without clearing data', () async {
    await dbService.accountsBox.put('acc_keep', {
      'id': 'acc_keep',
      'name': 'Keep Me',
      'type': 'bankAccount',
      'balance': {'minorUnits': 500, 'currencyCode': 'USD', 'decimalDigits': 2},
      'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
    });

    final backupDir = Directory('${tempDir.path}/out')..createSync();
    final create = await backupService.createBackup(
      passphrase: 'correct-pass',
      overrideDirectory: backupDir,
    );
    expect(create.isSuccess, isTrue);

    // Replace live data so a buggy clear would be visible.
    await dbService.accountsBox.put('acc_keep', {
      'id': 'acc_keep',
      'name': 'Keep Me',
      'type': 'bankAccount',
      'balance': {'minorUnits': 500, 'currencyCode': 'USD', 'decimalDigits': 2},
      'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
    });

    final restore = await backupService.restoreBackup(
      create.dataOrNull!,
      passphrase: 'wrong-pass!',
      overrideDirectory: backupDir,
    );
    expect(restore.isFailure, isTrue);
    expect(
      restore.failureOrNull!.message,
      'Wrong passphrase or corrupt backup',
    );
    expect(dbService.accountsBox.get('acc_keep')?['name'], 'Keep Me');
  });

  test('restoreBackup rejects corrupt snapshot before mutating', () async {
    await dbService.accountsBox.put('acc_live', {
      'id': 'acc_live',
      'name': 'Live',
      'type': 'bankAccount',
      'balance': {'minorUnits': 100, 'currencyCode': 'USD', 'decimalDigits': 2},
      'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
    });

    const passphrase = 'portable-pass';
    final backupDir = Directory('${tempDir.path}/corrupt')..createSync();
    final file = await _writeV2Envelope(
      directory: backupDir,
      passphrase: passphrase,
      snapshot: {
        'schemaVersion': 1,
        'accounts': {
          'bad': {'id': 'bad', 'name': 'Nope'},
        },
        'categories': <String, dynamic>{},
        'transactions': <String, dynamic>{},
        'budgets': <String, dynamic>{},
        'settings': <String, dynamic>{},
      },
    );

    final restore = await backupService.restoreBackup(
      file,
      passphrase: passphrase,
      overrideDirectory: backupDir,
    );
    expect(restore.isFailure, isTrue);
    expect(
      restore.failureOrNull!.message,
      'Backup contains a corrupt account',
    );
    expect(dbService.accountsBox.get('acc_live')?['name'], 'Live');
  });

  test('restoreBackup rolls back when apply fails mid-way', () async {
    await dbService.accountsBox.put('acc_prior', {
      'id': 'acc_prior',
      'name': 'Prior',
      'type': 'bankAccount',
      'balance': {'minorUnits': 900, 'currencyCode': 'USD', 'decimalDigits': 2},
      'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
    });

    final backupDir = Directory('${tempDir.path}/out')..createSync();
    final create = await backupService.createBackup(
      passphrase: 'portable-pass',
      overrideDirectory: backupDir,
    );
    expect(create.isSuccess, isTrue);

    // Change live data so restore target differs from prior.
    await dbService.accountsBox.clear();
    await dbService.accountsBox.put('acc_prior', {
      'id': 'acc_prior',
      'name': 'Prior Changed',
      'type': 'bankAccount',
      'balance': {'minorUnits': 900, 'currencyCode': 'USD', 'decimalDigits': 2},
      'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
    });

    HiveLocalBackupService.debugThrowAfterFirstBoxClear = () {
      throw StateError('simulated crash after first box');
    };
    addTearDown(() {
      HiveLocalBackupService.debugThrowAfterFirstBoxClear = null;
    });

    final restore = await backupService.restoreBackup(
      create.dataOrNull!,
      passphrase: 'portable-pass',
      overrideDirectory: backupDir,
    );
    expect(restore.isFailure, isTrue);
    expect(
      restore.failureOrNull!.message,
      'Restore failed; previous data reinstated',
    );
    expect(dbService.accountsBox.get('acc_prior')?['name'], 'Prior Changed');
  });

  test('createBackup rejects short passphrase', () async {
    final result = await backupService.createBackup(passphrase: 'short');
    expect(result.isFailure, isTrue);
    expect(
      result.failureOrNull!.message,
      'Passphrase must be at least 8 characters',
    );
  });

  test('restoreBackup fails on invalid file', () async {
    final bad = File('${tempDir.path}/bad.ispendbak')
      ..writeAsStringSync('not-json');
    final result = await backupService.restoreBackup(
      bad,
      passphrase: 'portable-pass',
    );
    expect(result.isFailure, isTrue);
  });

  test('legacy v1 restore still works with device secret', () async {
    const secret = 'device-bound-secret-hex';
    await settingsRepo.saveSettings(
      AppSettings.defaults.copyWith(backupSecretHex: secret),
    );
    await dbService.accountsBox.put('acc_legacy', {
      'id': 'acc_legacy',
      'name': 'Legacy',
      'type': 'bankAccount',
      'balance': {'minorUnits': 100, 'currencyCode': 'USD', 'decimalDigits': 2},
      'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
    });

    final digest = sha256.convert(utf8.encode(secret));
    final key = enc.Key(Uint8List.fromList(digest.bytes));
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    final snapshot = {
      'schemaVersion': 1,
      'accounts': {
        'acc_legacy': dbService.accountsBox.get('acc_legacy'),
      },
      'categories': <String, dynamic>{},
      'transactions': <String, dynamic>{},
      'budgets': <String, dynamic>{},
      'settings': <String, dynamic>{},
    };
    final encrypted = encrypter.encryptBytes(
      utf8.encode(jsonEncode(snapshot)),
      iv: iv,
    );
    final file = File('${tempDir.path}/legacy.ispendbak')
      ..writeAsStringSync(
        jsonEncode({
          'v': 1,
          'iv': base64Encode(iv.bytes),
          'data': encrypted.base64,
        }),
      );

    await dbService.accountsBox.clear();
    final restore = await backupService.restoreBackup(
      file,
      overrideDirectory: tempDir,
    );
    expect(restore.isSuccess, isTrue);
    expect(dbService.accountsBox.get('acc_legacy')?['name'], 'Legacy');
  });
}
