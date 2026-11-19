import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_settings.freezed.dart';
part 'app_settings.g.dart';

@freezed
abstract class AppSettings with _$AppSettings {
  const AppSettings._();

  const factory AppSettings({
    @Default('USD') String primaryCurrencyCode,
    @Default(false) bool biometricLockEnabled,
    @Default(false) bool hasCompletedFirstRun,
    /// When true, app uses [ThemeMode.dark]; otherwise light.
    @Default(false) bool darkModeEnabled,
    DateTime? lastBackupAt,
    String? backupSecretHex,
  }) = _AppSettings;

  factory AppSettings.fromJson(Map<String, dynamic> json) =>
      _$AppSettingsFromJson(json);

  static const AppSettings defaults = AppSettings();
}
