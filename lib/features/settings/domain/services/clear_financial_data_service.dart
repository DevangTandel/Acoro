import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:path_provider/path_provider.dart';

/// Deletes local `*.ispendbak` backup/safety files under [dir].
/// Returns how many files were removed.
int purgeLocalBackupFiles(Directory dir) {
  if (!dir.existsSync()) return 0;
  var deleted = 0;
  for (final entity in dir.listSync()) {
    if (entity is! File) continue;
    final name = entity.uri.pathSegments.isNotEmpty
        ? entity.uri.pathSegments.last
        : entity.path.split(Platform.pathSeparator).last;
    final isBackup = (name.startsWith('acoro_backup_') ||
            name.startsWith('pre_restore_')) &&
        name.endsWith('.ispendbak');
    if (!isBackup) continue;
    try {
      entity.deleteSync();
      deleted++;
    } catch (_) {
      // Best-effort.
    }
  }
  return deleted;
}

abstract interface class ClearFinancialDataService {
  Future<Result<void>> clearAllFinancialData({Directory? documentsDirectory});
}

@LazySingleton(as: ClearFinancialDataService)
class HiveClearFinancialDataService implements ClearFinancialDataService {
  HiveClearFinancialDataService(
    this._dbService,
    this._categoryRepository,
    this._settingsRepository,
  );

  final HiveDatabaseService _dbService;
  final CategoryRepository _categoryRepository;
  final SettingsRepository _settingsRepository;

  @override
  Future<Result<void>> clearAllFinancialData({
    Directory? documentsDirectory,
  }) async {
    try {
      await _dbService.clearAll();
      await _categoryRepository.seedDefaultCategoriesIfNeeded();
      await _settingsRepository.saveSettings(AppSettings.defaults);
      try {
        final dir = documentsDirectory ?? await getApplicationDocumentsDirectory();
        purgeLocalBackupFiles(dir);
      } catch (_) {
        // Best-effort backup purge; wipe already succeeded.
      }
      return const Result.success(null);
    } catch (error) {
      return Result.failure(
        AppFailure.unexpected(
          message: 'Failed to delete financial data',
          error: error,
        ),
      );
    }
  }
}
