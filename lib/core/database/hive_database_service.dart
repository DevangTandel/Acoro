import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_encryption_key_store.dart';

/// Centralized Hive box management with AES-at-rest encryption.
///
/// Supports production Flutter initialization and isolated directory paths
/// for fast, deterministic unit tests. Plain (pre-encryption) boxes are
/// migrated once into encrypted boxes on first open.
@lazySingleton
class HiveDatabaseService {
  HiveDatabaseService(this._keyStore);

  final HiveEncryptionKeyStore _keyStore;

  static const String accountsBoxName = 'accounts_box';
  static const String categoriesBoxName = 'categories_box';
  static const String transactionsBoxName = 'transactions_box';
  static const String budgetsBoxName = 'budgets_box';
  static const String settingsBoxName = 'settings_box';
  static const String ledgerPendingBoxName = 'ledger_pending_box';

  static const List<String> _allBoxNames = [
    accountsBoxName,
    categoriesBoxName,
    transactionsBoxName,
    budgetsBoxName,
    settingsBoxName,
    ledgerPendingBoxName,
  ];

  bool _isInitialized = false;
  HiveAesCipher? _cipher;

  bool get isInitialized => _isInitialized;

  /// True after [init] when boxes were opened with an encryption cipher.
  bool get isEncryptedAtRest => _cipher != null;

  Future<void> init({String? testPath}) async {
    if (_isInitialized) return;

    if (testPath != null) {
      Hive.init(testPath);
    } else {
      await Hive.initFlutter();
    }

    final key = await _keyStore.getOrCreateKey();
    final cipher = HiveAesCipher(key);
    _cipher = cipher;

    await Future.wait([
      for (final name in _allBoxNames) _openEncryptedBox(name, cipher),
    ]);

    _isInitialized = true;
  }

  /// Opens [name] with [cipher], migrating a legacy plain box when needed.
  Future<Box<Map<dynamic, dynamic>>> _openEncryptedBox(
    String name,
    HiveAesCipher cipher,
  ) async {
    try {
      return await Hive.openBox<Map<dynamic, dynamic>>(
        name,
        encryptionCipher: cipher,
      );
    } catch (_) {
      // Likely a pre-2E plain box. Migrate contents into a fresh encrypted box.
      if (!await Hive.boxExists(name)) {
        rethrow;
      }

      final plain = await Hive.openBox<Map<dynamic, dynamic>>(name);
      final snapshot = <dynamic, Map<dynamic, dynamic>>{};
      for (final key in plain.keys) {
        final value = plain.get(key);
        if (value is Map) {
          snapshot[key] = Map<dynamic, dynamic>.from(value);
        }
      }
      await plain.close();
      await Hive.deleteBoxFromDisk(name);

      final encrypted = await Hive.openBox<Map<dynamic, dynamic>>(
        name,
        encryptionCipher: cipher,
      );
      for (final entry in snapshot.entries) {
        await encrypted.put(entry.key, entry.value);
      }
      return encrypted;
    }
  }

  Box<Map<dynamic, dynamic>> get accountsBox =>
      Hive.box<Map<dynamic, dynamic>>(accountsBoxName);

  Box<Map<dynamic, dynamic>> get categoriesBox =>
      Hive.box<Map<dynamic, dynamic>>(categoriesBoxName);

  Box<Map<dynamic, dynamic>> get transactionsBox =>
      Hive.box<Map<dynamic, dynamic>>(transactionsBoxName);

  Box<Map<dynamic, dynamic>> get budgetsBox =>
      Hive.box<Map<dynamic, dynamic>>(budgetsBoxName);

  Box<Map<dynamic, dynamic>> get settingsBox =>
      Hive.box<Map<dynamic, dynamic>>(settingsBoxName);

  Box<Map<dynamic, dynamic>> get ledgerPendingBox =>
      Hive.box<Map<dynamic, dynamic>>(ledgerPendingBoxName);

  Future<void> clearAll() async {
    if (!_isInitialized) return;
    await Future.wait([
      accountsBox.clear(),
      categoriesBox.clear(),
      transactionsBox.clear(),
      budgetsBox.clear(),
      settingsBox.clear(),
      ledgerPendingBox.clear(),
    ]);
  }

  /// Closes Hive, deletes all finance boxes from disk, and clears the AES key.
  ///
  /// Safe to call when [init] failed mid-way — used by startup recovery wipe.
  Future<void> wipeLocalData() async {
    try {
      if (_isInitialized) {
        await Hive.close();
      }
    } catch (_) {
      // Best-effort close before deleting.
    }
    _cipher = null;
    _isInitialized = false;

    for (final name in _allBoxNames) {
      try {
        if (await Hive.boxExists(name)) {
          await Hive.deleteBoxFromDisk(name);
        }
      } catch (_) {
        // Continue wiping remaining boxes.
      }
    }

    await _keyStore.clearKey();
  }

  Future<void> close() async {
    if (!_isInitialized) return;
    await Hive.close();
    _cipher = null;
    _isInitialized = false;
  }
}
