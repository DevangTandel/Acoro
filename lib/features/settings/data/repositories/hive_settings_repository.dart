import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/core/error/app_failure.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';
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

  UserProfile _readProfile() {
    final raw = _dbService.settingsBox.get(profileKey);
    if (raw == null) return UserProfile.defaults;
    try {
      return UserProfile.fromJson(_asStringKeyedMap(raw));
    } catch (_) {
      return UserProfile.defaults;
    }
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
  Stream<UserProfile> watchProfile() {
    return Stream<UserProfile>.multi((controller) {
      controller.add(_readProfile());
      final sub = _dbService.settingsBox.watch(key: profileKey).listen(
        (_) => controller.add(_readProfile()),
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<Result<UserProfile>> getProfile() async {
    try {
      return Result.success(_readProfile());
    } catch (error) {
      return Result.failure(
        AppFailure.database(message: 'Failed to load profile', error: error),
      );
    }
  }

  @override
  Future<Result<UserProfile>> saveProfile(UserProfile profile) async {
    try {
      await _dbService.settingsBox.put(profileKey, profile.toJson());
      return Result.success(profile);
    } catch (error) {
      return Result.failure(
        AppFailure.database(message: 'Failed to save profile', error: error),
      );
    }
  }

  @override
  Stream<AppSettings> watchSettings() {
    return Stream<AppSettings>.multi((controller) {
      controller.add(_readSettings());
      final sub = _dbService.settingsBox.watch(key: settingsKey).listen(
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
      if (!_dbService.settingsBox.containsKey(profileKey)) {
        await _dbService.settingsBox.put(
          profileKey,
          UserProfile.defaults.toJson(),
        );
      }
      if (!_dbService.settingsBox.containsKey(settingsKey)) {
        await _dbService.settingsBox.put(
          settingsKey,
          AppSettings.defaults.toJson(),
        );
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
