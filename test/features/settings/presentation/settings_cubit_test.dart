import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  late _MockSettingsRepository mockRepo;

  setUpAll(() {
    registerFallbackValue(UserProfile.defaults);
    registerFallbackValue(AppSettings.defaults);
  });

  setUp(() {
    mockRepo = _MockSettingsRepository();
    when(() => mockRepo.seedDefaultsIfNeeded()).thenAnswer(
      (_) async => const Result.success(null),
    );
    when(() => mockRepo.watchProfile()).thenAnswer(
      (_) => Stream.value(UserProfile.defaults),
    );
    when(() => mockRepo.watchSettings()).thenAnswer(
      (_) => Stream.value(AppSettings.defaults),
    );
    when(() => mockRepo.saveProfile(any())).thenAnswer(
      (invocation) async =>
          Result.success(invocation.positionalArguments.first as UserProfile),
    );
    when(() => mockRepo.saveSettings(any())).thenAnswer(
      (invocation) async =>
          Result.success(invocation.positionalArguments.first as AppSettings),
    );
  });

  test('initialize seeds defaults and loads profile/settings', () async {
    final cubit = SettingsCubit(mockRepo);
    addTearDown(cubit.close);
    await cubit.initialize();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cubit.state.status, SettingsStatus.loaded);
    expect(cubit.state.profile.displayName, 'Alexander Vance');
    expect(cubit.state.settings.primaryCurrencyCode, 'USD');
  });

  test('updateProfile and setters persist via repository', () async {
    final cubit = SettingsCubit(mockRepo);
    addTearDown(cubit.close);
    await cubit.initialize();
    await cubit.updateProfile(displayName: 'Devang', email: 'devang@test.com');
    await cubit.setPrimaryCurrency('INR');
    await cubit.setBiometricLock(true);
    await cubit.markBackupCompleted(DateTime.utc(2026, 11, 3));

    verify(() => mockRepo.saveProfile(any())).called(1);
    verify(() => mockRepo.saveSettings(any())).called(greaterThanOrEqualTo(3));
  });

  blocTest<SettingsCubit, SettingsState>(
    'initialize emits loading then loaded',
    build: () => SettingsCubit(mockRepo),
    act: (cubit) => cubit.initialize(),
    wait: const Duration(milliseconds: 30),
    expect: () => [
      isA<SettingsState>().having(
        (s) => s.status,
        'status',
        SettingsStatus.loading,
      ),
      isA<SettingsState>().having(
        (s) => s.status,
        'status',
        SettingsStatus.loaded,
      ),
    ],
  );
}
