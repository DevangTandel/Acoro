import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/domain/currency_option.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';

@LazySingleton(as: SettingsRepository)
class HiveSettingsRepository implements SettingsRepository {
  HiveSettingsRepository(this._dbService);

  final HiveDatabaseService _dbService;

  static const String profileKey = 'profile';
  static const String settingsKey = 'app_settings';

  Map<String, dynamic> _asStringKeyedMap(Map<dynamic, dynamic> raw) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }

  AppSettings _readSettings() {
    final raw = _dbService.settingsBox.get(settingsKey);
    if (raw == null) return AppSettings.defaults;
    try {
      return AppSettings.fromJson(_asStringKeyedMap(raw));
    } catch (_) {
      return AppSettings.defaults;
    }
  }

  @override
  Stream<AppSettings> watchSettings() {
    return Stream<AppSettings>.multi((controller) {
      controller.add(_readSettings());
      final sub = _dbService.settingsBox
          .watch(key: settingsKey)
          .listen(
            (_) => controller.add(_readSettings()),
            onError: controller.addError,
          );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<Result<AppSettings>> getSettings() async {
    try {
      return Result.success(_readSettings());
    } catch (error) {
      return Result.failure(
        AppFailure.database(message: 'Failed to load settings', error: error),
      );
    }
  }

  @override
  Future<Result<AppSettings>> saveSettings(AppSettings settings) async {
    try {
      await _dbService.settingsBox.put(settingsKey, settings.toJson());
      return Result.success(settings);
    } catch (error) {
      return Result.failure(
        AppFailure.database(message: 'Failed to save settings', error: error),
      );
    }
  }

  @override
  Future<Result<void>> seedDefaultsIfNeeded() async {
    try {
      if (!_dbService.settingsBox.containsKey(settingsKey)) {
        final localeName =
            PlatformDispatcher.instance.locale.toLanguageTag();
        final currency = CurrencyOption.guessFromLocaleName(localeName);
        final seeded = AppSettings.defaults.copyWith(
          primaryCurrencyCode: currency,
        );
        await _dbService.settingsBox.put(settingsKey, seeded.toJson());
      }
      return const Result.success(null);
    } catch (error) {
      return Result.failure(
        AppFailure.database(
          message: 'Failed to seed settings defaults',
          error: error,
        ),
      );
    }
  }
}
