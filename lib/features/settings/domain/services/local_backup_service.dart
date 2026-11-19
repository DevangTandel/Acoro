import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/accounts/domain/entities/account.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/transactions/domain/entities/transaction_entity.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart';

abstract interface class LocalBackupService {
  /// Creates a portable passphrase-protected `.ispendbak` (envelope v2).
  Future<Result<File>> createBackup({
    required String passphrase,
    Directory? overrideDirectory,
  });

  /// Restores from a backup file.
  ///
  /// Envelope v2 requires [passphrase]. Legacy v1 files use the device-local
  /// settings secret (same device only).
  ///
  /// Validates the snapshot before mutating Hive. Takes a pre-restore safety
  /// snapshot and rolls back if apply fails.
  Future<Result<void>> restoreBackup(
    File file, {
    String? passphrase,
    Directory? overrideDirectory,
  });
}

@LazySingleton(as: LocalBackupService)
class HiveLocalBackupService implements LocalBackupService {
  HiveLocalBackupService(this._dbService, this._settingsRepository);

  final HiveDatabaseService _dbService;
  final SettingsRepository _settingsRepository;

  /// Snapshot payload schema (accounts/settings shape), independent of envelope.
  static const int snapshotSchemaVersion = 1;

  static const int envelopeVersionV1 = 1;
  static const int envelopeVersionV2 = 2;

  static const String kdfPbkdf2Sha256 = 'pbkdf2-sha256';
  static const int pbkdf2Iterations = 100000;
  static const int saltByteLength = 16;
  static const int derivedKeyLength = 32;
  static const int minPassphraseLength = 8;

  static const List<String> _requiredSnapshotKeys = [
    'accounts',
    'categories',
    'transactions',
    'budgets',
    'settings',
  ];

  /// Test-only: throw after the first box is cleared during restore apply.
  @visibleForTesting
  static void Function()? debugThrowAfterFirstBoxClear;

  /// Legacy: device-bound secret for v1 envelopes only.
  Future<String?> _legacyBackupSecretOrNull() async {
    final settingsResult = await _settingsRepository.getSettings();
    final current = settingsResult.dataOrNull ?? AppSettings.defaults;
    final secret = current.backupSecretHex;
    if (secret == null || secret.isEmpty) return null;
    return secret;
  }

  enc.Key _keyFromSecretHex(String secretHex) {
    final digest = sha256.convert(utf8.encode(secretHex));
    return enc.Key(Uint8List.fromList(digest.bytes));
  }

  Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  Uint8List _deriveKeyFromPassphrase({
    required String passphrase,
    required Uint8List salt,
    required int iterations,
  }) {
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, iterations, derivedKeyLength));
    return derivator.process(Uint8List.fromList(utf8.encode(passphrase)));
  }

  Result<void> _validatePassphrase(String passphrase) {
    if (passphrase.length < minPassphraseLength) {
      return const Result.failure(
        AppFailure.validation(
          message: 'Passphrase must be at least 8 characters',
        ),
      );
    }
    return const Result.success(null);
  }

  Map<String, dynamic> _asStringKeyedMap(Map<dynamic, dynamic> raw) {
    return Map<String, dynamic>.from(
      raw.map((k, v) => MapEntry(k.toString(), v)),
    );
  }

  /// Returns a failure if [snapshot] is missing keys or has unparseable rows.
  Result<void> _validateSnapshot(Map<String, dynamic> snapshot) {
    if ((snapshot['schemaVersion'] as int?) != snapshotSchemaVersion) {
      return const Result.failure(
        AppFailure.validation(message: 'Unsupported backup version'),
      );
    }

    for (final key in _requiredSnapshotKeys) {
      final value = snapshot[key];
      if (value is! Map) {
        return Result.failure(
          AppFailure.validation(
            message: 'Backup is missing or corrupt section: $key',
          ),
        );
      }
    }

    final accounts = snapshot['accounts'] as Map;
    for (final entry in accounts.entries) {
      try {
        if (entry.value is! Map) {
          return const Result.failure(
            AppFailure.validation(message: 'Backup contains a corrupt account'),
          );
        }
        Account.fromJson(_asStringKeyedMap(entry.value as Map));
      } catch (_) {
        return const Result.failure(
          AppFailure.validation(message: 'Backup contains a corrupt account'),
        );
      }
    }

    final transactions = snapshot['transactions'] as Map;
    for (final entry in transactions.entries) {
      try {
        if (entry.value is! Map) {
          return const Result.failure(
            AppFailure.validation(
              message: 'Backup contains a corrupt transaction',
            ),
          );
        }
        TransactionEntity.fromJson(_asStringKeyedMap(entry.value as Map));
      } catch (_) {
        return const Result.failure(
          AppFailure.validation(
            message: 'Backup contains a corrupt transaction',
          ),
        );
      }
    }

    return const Result.success(null);
  }

  Map<String, dynamic> _sanitizeSettingsDump(Map<String, dynamic> settings) {
    final out = <String, dynamic>{};
    for (final entry in settings.entries) {
      final value = Map<String, dynamic>.from(entry.value as Map);
      value.remove('backupSecretHex');
      out[entry.key] = value;
    }
    return out;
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
      'schemaVersion': snapshotSchemaVersion,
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
      'settings': _sanitizeSettingsDump(
        dump(
          _dbService.settingsBox.keys,
          _dbService.settingsBox.get,
        ),
      ),
    };
  }

  Future<void> _writeBoxData(
    Box<Map<dynamic, dynamic>> box,
    Map<String, dynamic>? data,
  ) async {
    await box.clear();
    if (data == null) return;
    for (final entry in data.entries) {
      if (entry.value is! Map) continue;
      await box.put(
        entry.key,
        Map<dynamic, dynamic>.from(entry.value as Map),
      );
    }
  }

  Future<void> _applySnapshot(Map<String, dynamic> snapshot) async {
    var clearedOnce = false;
    Future<void> restoreBox(
      Box<Map<dynamic, dynamic>> box,
      Map<String, dynamic>? data,
    ) async {
      await _writeBoxData(box, data);
      if (!clearedOnce) {
        clearedOnce = true;
        debugThrowAfterFirstBoxClear?.call();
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

    // Never keep a device-bound secret from a restored snapshot.
    final settings =
        (await _settingsRepository.getSettings()).dataOrNull ??
            AppSettings.defaults;
    await _settingsRepository.saveSettings(
      settings.copyWith(backupSecretHex: null),
    );
  }

  Future<Directory> _documentsDirectoryOrFallback(Directory fallback) async {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (_) {
      return fallback;
    }
  }

  Future<File> _writeSafetySnapshotFile({
    required Map<String, dynamic> snapshot,
    required Directory directory,
  }) async {
    final passphraseBytes = _randomBytes(24);
    final passphrase = base64UrlEncode(passphraseBytes);
    final salt = _randomBytes(saltByteLength);
    final keyBytes = _deriveKeyFromPassphrase(
      passphrase: passphrase,
      salt: salt,
      iterations: pbkdf2Iterations,
    );
    final key = enc.Key(keyBytes);
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    final encrypted = encrypter.encryptBytes(
      utf8.encode(jsonEncode(snapshot)),
      iv: iv,
    );

    final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final file = File('${directory.path}/pre_restore_$stamp.ispendbak');
    await file.writeAsString(
      jsonEncode({
        'v': envelopeVersionV2,
        'kdf': kdfPbkdf2Sha256,
        'iterations': pbkdf2Iterations,
        'salt': base64Encode(salt),
        'iv': base64Encode(iv.bytes),
        'data': encrypted.base64,
        // Session-only rollback key; file is deleted after successful restore.
        'sessionPassphrase': passphrase,
      }),
    );
    return file;
  }

  Future<void> _rollbackFromSafetyFile(File safetyFile) async {
    final raw =
        jsonDecode(await safetyFile.readAsString()) as Map<String, dynamic>;
    final passphrase = raw['sessionPassphrase'] as String?;
    if (passphrase == null) {
      throw StateError('Pre-restore safety file missing session passphrase');
    }
    final salt = Uint8List.fromList(base64Decode(raw['salt'] as String));
    final iterations = raw['iterations'] as int;
    final iv = enc.IV.fromBase64(raw['iv'] as String);
    final data = enc.Encrypted.fromBase64(raw['data'] as String);
    final key = enc.Key(
      _deriveKeyFromPassphrase(
        passphrase: passphrase,
        salt: salt,
        iterations: iterations,
      ),
    );
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    final decrypted = encrypter.decryptBytes(data, iv: iv);
    final snapshot =
        jsonDecode(utf8.decode(decrypted)) as Map<String, dynamic>;
    // Bypass debug throw during rollback.
    final previousHook = debugThrowAfterFirstBoxClear;
    debugThrowAfterFirstBoxClear = null;
    try {
      await _applySnapshot(snapshot);
    } finally {
      debugThrowAfterFirstBoxClear = previousHook;
    }
  }

  @override
  Future<Result<File>> createBackup({
    required String passphrase,
    Directory? overrideDirectory,
  }) async {
    final validation = _validatePassphrase(passphrase);
    if (validation.isFailure) return Result.failure(validation.failureOrNull!);

    try {
      final salt = _randomBytes(saltByteLength);
      final keyBytes = _deriveKeyFromPassphrase(
        passphrase: passphrase,
        salt: salt,
        iterations: pbkdf2Iterations,
      );
      final key = enc.Key(keyBytes);
      final iv = enc.IV.fromSecureRandom(16);
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      final plain = utf8.encode(jsonEncode(_snapshotBoxes()));
      final encrypted = encrypter.encryptBytes(plain, iv: iv);

      final payload = jsonEncode({
        'v': envelopeVersionV2,
        'kdf': kdfPbkdf2Sha256,
        'iterations': pbkdf2Iterations,
        'salt': base64Encode(salt),
        'iv': base64Encode(iv.bytes),
        'data': encrypted.base64,
      });

      final dir = overrideDirectory ?? await getApplicationDocumentsDirectory();
      final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
      final file = File('${dir.path}/acoro_backup_$stamp.ispendbak');
      await file.writeAsString(payload);

      final settings =
          (await _settingsRepository.getSettings()).dataOrNull ??
              AppSettings.defaults;
      await _settingsRepository.saveSettings(
        settings.copyWith(lastBackupAt: DateTime.now().toUtc()),
      );

      return Result.success(file);
    } catch (error) {
      return Result.failure(
        AppFailure.unexpected(message: 'Backup failed', error: error),
      );
    }
  }

  @override
  Future<Result<void>> restoreBackup(
    File file, {
    String? passphrase,
    Directory? overrideDirectory,
  }) async {
    File? safetyFile;
    try {
      final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final version = raw['v'] as int? ?? envelopeVersionV1;
      final iv = enc.IV.fromBase64(raw['iv'] as String);
      final data = enc.Encrypted.fromBase64(raw['data'] as String);

      late final enc.Key key;
      if (version == envelopeVersionV2) {
        final pass = passphrase?.trim() ?? '';
        final validation = _validatePassphrase(pass);
        if (validation.isFailure) {
          return Result.failure(validation.failureOrNull!);
        }
        final saltB64 = raw['salt'] as String?;
        final iterations = raw['iterations'] as int?;
        final kdf = raw['kdf'] as String?;
        if (saltB64 == null ||
            iterations == null ||
            iterations < 1 ||
            kdf != kdfPbkdf2Sha256) {
          return const Result.failure(
            AppFailure.validation(message: 'Unsupported or corrupt backup file'),
          );
        }
        final salt = Uint8List.fromList(base64Decode(saltB64));
        key = enc.Key(
          _deriveKeyFromPassphrase(
            passphrase: pass,
            salt: salt,
            iterations: iterations,
          ),
        );
      } else if (version == envelopeVersionV1) {
        final secret = await _legacyBackupSecretOrNull();
        if (secret == null) {
          return const Result.failure(
            AppFailure.validation(
              message:
                  'This is a legacy device-bound backup. Create a new Backup Now with a passphrase to move data between devices.',
            ),
          );
        }
        key = _keyFromSecretHex(secret);
      } else {
        return const Result.failure(
          AppFailure.validation(message: 'Unsupported backup version'),
        );
      }

      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
      late final List<int> decrypted;
      try {
        decrypted = encrypter.decryptBytes(data, iv: iv);
      } catch (_) {
        return Result.failure(
          AppFailure.validation(
            message: version == envelopeVersionV2
                ? 'Wrong passphrase or corrupt backup'
                : 'Restore failed. Check the backup file.',
          ),
        );
      }

      final snapshot =
          jsonDecode(utf8.decode(decrypted)) as Map<String, dynamic>;

      final validation = _validateSnapshot(snapshot);
      if (validation.isFailure) {
        return Result.failure(validation.failureOrNull!);
      }

      // Safety snapshot of current data before any clear.
      final prior = _snapshotBoxes();
      final dir = overrideDirectory ??
          await _documentsDirectoryOrFallback(file.parent);
      safetyFile = await _writeSafetySnapshotFile(
        snapshot: prior,
        directory: dir,
      );

      try {
        await _applySnapshot(snapshot);
      } catch (error) {
        try {
          await _rollbackFromSafetyFile(safetyFile);
        } catch (rollbackError) {
          return Result.failure(
            AppFailure.unexpected(
              message:
                  'Restore failed and rollback also failed. Check the backup file.',
              error: rollbackError,
            ),
          );
        }
        return Result.failure(
          AppFailure.unexpected(
            message: 'Restore failed; previous data reinstated',
            error: error,
          ),
        );
      }

      try {
        if (await safetyFile.exists()) {
          await safetyFile.delete();
        }
      } catch (_) {
        // Best-effort cleanup.
      }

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
