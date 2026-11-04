import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/categories/domain/repositories/category_repository.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';

abstract interface class ClearFinancialDataService {
  Future<Result<void>> clearAllFinancialData();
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
  Future<Result<void>> clearAllFinancialData() async {
    try {
      await _dbService.clearAll();
      await _categoryRepository.seedDefaultCategoriesIfNeeded();
      await _settingsRepository.saveProfile(UserProfile.defaults);
      await _settingsRepository.saveSettings(AppSettings.defaults);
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
