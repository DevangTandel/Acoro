import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:hive_ce/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:path_provider/path_provider.dart';

abstract interface class LocalBackupService {
  Future<Result<File>> createBackup({Directory? overrideDirectory});

  Future<Result<void>> restoreBackup(File file);
}

@LazySingleton(as: LocalBackupService)
class HiveLocalBackupService implements LocalBackupService {
  HiveLocalBackupService(this._dbService, this._settingsRepository);

  final HiveDatabaseService _dbService;
  final SettingsRepository _settingsRepository;

  static const int schemaVersion = 1;

  Future<String> _ensureBackupSecret() async {
    final settingsResult = await _settingsRepository.getSettings();
    final current = settingsResult.dataOrNull ?? AppSettings.defaults;
    if (current.backupSecretHex != null &&
        current.backupSecretHex!.isNotEmpty) {
      return current.backupSecretHex!;
    }
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await _settingsRepository.saveSettings(
      current.copyWith(backupSecretHex: hex),
    );
    return hex;
  }

  enc.Key _keyFromSecret(String secretHex) {
    final digest = sha256.convert(utf8.encode(secretHex));
    return enc.Key(Uint8List.fromList(digest.bytes));
  }

  Map<String, dynamic> _snapshotBoxes() {
    Map<String, dynamic> dump(
      Iterable<dynamic> keys,
      dynamic Function(dynamic) read,
    ) {
      final map = <String, dynamic>{};
      for (final key in keys) {
        final value = read(key);
        if (value is Map) {
          map[key.toString()] = Map<String, dynamic>.from(
            value.map((k, v) => MapEntry(k.toString(), v)),
          );
        }
      }
      return map;
    }

    return {
      'schemaVersion': schemaVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'accounts': dump(
        _dbService.accountsBox.keys,
        _dbService.accountsBox.get,
      ),
      'categories': dump(
        _dbService.categoriesBox.keys,
        _dbService.categoriesBox.get,
      ),
      'transactions': dump(
        _dbService.transactionsBox.keys,
        _dbService.transactionsBox.get,
      ),
      'budgets': dump(
        _dbService.budgetsBox.keys,
        _dbService.budgetsBox.get,
      ),
      'settings': dump(
        _dbService.settingsBox.keys,
        _dbService.settingsBox.get,
      ),
    };
  }

  @override
  Future<Result<File>> createBackup({Directory? overrideDirectory}) async {
    try {
      final secret = await _ensureBackupSecret();
      final key = _keyFromSecret(secret);
      final iv = enc.IV.fromSecureRandom(16);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      final plain = utf8.encode(jsonEncode(_snapshotBoxes()));
      final encrypted = encrypter.encryptBytes(plain, iv: iv);

      final payload = jsonEncode({
        'v': schemaVersion,
        'iv': base64Encode(iv.bytes),
        'data': encrypted.base64,
      });

      final dir = overrideDirectory ?? await getApplicationDocumentsDirectory();
      final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
      final file = File('${dir.path}/ispend_backup_$stamp.ispendbak');
      await file.writeAsString(payload);

      final settings = (await _settingsRepository.getSettings()).dataOrNull ??
          AppSettings.defaults;
      await _settingsRepository.saveSettings(
        settings.copyWith(
          lastBackupAt: DateTime.now().toUtc(),
          backupSecretHex: secret,
        ),
      );

      return Result.success(file);
    } catch (error) {
      return Result.failure(
        AppFailure.unexpected(message: 'Backup failed', error: error),
      );
    }
  }

  @override
  Future<Result<void>> restoreBackup(File file) async {
    try {
      final secret = await _ensureBackupSecret();
      final key = _keyFromSecret(secret);
      final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final iv = enc.IV.fromBase64(raw['iv'] as String);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      final decrypted = encrypter.decryptBytes(
        enc.Encrypted.fromBase64(raw['data'] as String),
        iv: iv,
      );
      final snapshot =
          jsonDecode(utf8.decode(decrypted)) as Map<String, dynamic>;
      if ((snapshot['schemaVersion'] as int?) != schemaVersion) {
        return const Result.failure(
          AppFailure.validation(message: 'Unsupported backup version'),
        );
      }

      Future<void> restoreBox(
        Box<Map<dynamic, dynamic>> box,
        Map<String, dynamic>? data,
      ) async {
        await box.clear();
        if (data == null) return;
        for (final entry in data.entries) {
          await box.put(
            entry.key,
            Map<dynamic, dynamic>.from(entry.value as Map),
          );
        }
      }

      await restoreBox(
        _dbService.accountsBox,
        (snapshot['accounts'] as Map?)?.cast<String, dynamic>(),
      );
      await restoreBox(
        _dbService.categoriesBox,
        (snapshot['categories'] as Map?)?.cast<String, dynamic>(),
      );
      await restoreBox(
        _dbService.transactionsBox,
        (snapshot['transactions'] as Map?)?.cast<String, dynamic>(),
      );
      await restoreBox(
        _dbService.budgetsBox,
        (snapshot['budgets'] as Map?)?.cast<String, dynamic>(),
      );
      await restoreBox(
        _dbService.settingsBox,
        (snapshot['settings'] as Map?)?.cast<String, dynamic>(),
      );

      return const Result.success(null);
    } catch (error) {
      return Result.failure(
        AppFailure.unexpected(
          message: 'Restore failed. Check the backup file.',
          error: error,
        ),
      );
    }
  }
}
