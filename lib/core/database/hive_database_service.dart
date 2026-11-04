import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:injectable/injectable.dart';

/// Centralized Hive box management.
/// Supports both production Flutter initialization and isolated directory paths
/// for fast, deterministic unit tests.
@lazySingleton
class HiveDatabaseService {
  static const String accountsBoxName = 'accounts_box';
  static const String categoriesBoxName = 'categories_box';
  static const String transactionsBoxName = 'transactions_box';
  static const String budgetsBoxName = 'budgets_box';
  static const String settingsBoxName = 'settings_box';

  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  Future<void> init({String? testPath}) async {
    if (_isInitialized) return;

    if (testPath != null) {
      Hive.init(testPath);
    } else {
      await Hive.initFlutter();
    }

    await Future.wait([
      Hive.openBox<Map<dynamic, dynamic>>(accountsBoxName),
      Hive.openBox<Map<dynamic, dynamic>>(categoriesBoxName),
      Hive.openBox<Map<dynamic, dynamic>>(transactionsBoxName),
      Hive.openBox<Map<dynamic, dynamic>>(budgetsBoxName),
      Hive.openBox<Map<dynamic, dynamic>>(settingsBoxName),
    ]);

    _isInitialized = true;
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

  Future<void> clearAll() async {
    if (!_isInitialized) return;
    await Future.wait([
      accountsBox.clear(),
      categoriesBox.clear(),
      transactionsBox.clear(),
      budgetsBox.clear(),
      settingsBox.clear(),
    ]);
  }

  Future<void> close() async {
    if (!_isInitialized) return;
    await Hive.close();
    _isInitialized = false;
  }
}
