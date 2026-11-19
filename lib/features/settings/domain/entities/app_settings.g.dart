// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppSettings _$AppSettingsFromJson(Map<String, dynamic> json) => _AppSettings(
  primaryCurrencyCode: json['primaryCurrencyCode'] as String? ?? 'USD',
  biometricLockEnabled: json['biometricLockEnabled'] as bool? ?? false,
  hasCompletedFirstRun: json['hasCompletedFirstRun'] as bool? ?? false,
  darkModeEnabled: json['darkModeEnabled'] as bool? ?? false,
  lastBackupAt: json['lastBackupAt'] == null
      ? null
      : DateTime.parse(json['lastBackupAt'] as String),
  backupSecretHex: json['backupSecretHex'] as String?,
);

Map<String, dynamic> _$AppSettingsToJson(_AppSettings instance) =>
    <String, dynamic>{
      'primaryCurrencyCode': instance.primaryCurrencyCode,
      'biometricLockEnabled': instance.biometricLockEnabled,
      'hasCompletedFirstRun': instance.hasCompletedFirstRun,
      'darkModeEnabled': instance.darkModeEnabled,
      'lastBackupAt': instance.lastBackupAt?.toIso8601String(),
      'backupSecretHex': instance.backupSecretHex,
    };
