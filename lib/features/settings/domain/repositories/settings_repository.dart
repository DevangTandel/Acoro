import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';

abstract interface class SettingsRepository {
  Stream<UserProfile> watchProfile();

  Future<Result<UserProfile>> getProfile();

  Future<Result<UserProfile>> saveProfile(UserProfile profile);

  Stream<AppSettings> watchSettings();

  Future<Result<AppSettings>> getSettings();

  Future<Result<AppSettings>> saveSettings(AppSettings settings);

  /// Ensures default profile + settings exist when the settings box is empty.
  Future<Result<void>> seedDefaultsIfNeeded();
}
