import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/database/hive_database_service.dart';
import 'package:ispend/features/settings/data/repositories/hive_settings_repository.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';

void main() {
  late Directory tempDir;
  late HiveDatabaseService dbService;
  late HiveSettingsRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ispend_settings_repo_');
    dbService = HiveDatabaseService();
    await dbService.init(testPath: tempDir.path);
    repository = HiveSettingsRepository(dbService);
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('seeds defaults, saves profile/settings, and emits watch updates', () async {
    final seed = await repository.seedDefaultsIfNeeded();
    expect(seed.isSuccess, isTrue);

    final profile = await repository.getProfile();
    expect(profile.dataOrNull?.displayName, 'Alexander Vance');
    expect(profile.dataOrNull?.email, 'vance.a@corporate.com');

    final settings = await repository.getSettings();
    expect(settings.dataOrNull?.primaryCurrencyCode, 'USD');
    expect(settings.dataOrNull?.biometricLockEnabled, isFalse);

    final profileEvents = <UserProfile>[];
    final settingsEvents = <AppSettings>[];
    final profileSub = repository.watchProfile().listen(profileEvents.add);
    final settingsSub = repository.watchSettings().listen(settingsEvents.add);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final savedProfile = await repository.saveProfile(
      const UserProfile(
        displayName: 'Devang Shah',
        email: 'devang@example.com',
      ),
    );
    expect(savedProfile.isSuccess, isTrue);

    final savedSettings = await repository.saveSettings(
      AppSettings(
        primaryCurrencyCode: 'EUR',
        biometricLockEnabled: true,
        lastBackupAt: DateTime.utc(2026, 11, 3, 12),
      ),
    );
    expect(savedSettings.isSuccess, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(profileEvents.last.displayName, 'Devang Shah');
    expect(settingsEvents.last.primaryCurrencyCode, 'EUR');
    expect(settingsEvents.last.biometricLockEnabled, isTrue);

    await profileSub.cancel();
    await settingsSub.cancel();
  });
}
