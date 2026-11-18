import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ispend/core/error/result.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/domain/services/biometric_auth_service.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:ispend/features/settings/presentation/widgets/biometric_gate.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _FakeBiometricAuthService implements BiometricAuthService {
  bool nextResult = true;
  int authenticateCalls = 0;

  @override
  Future<bool> authenticate({String reason = 'Unlock ACORO'}) async {
    authenticateCalls++;
    return nextResult;
  }

  @override
  Future<bool> isDeviceSupported() async => true;
}

void main() {
  late _MockSettingsRepository settingsRepo;
  late _FakeBiometricAuthService biometric;

  setUpAll(() {
    registerFallbackValue(AppSettings.defaults);
  });

  setUp(() {
    settingsRepo = _MockSettingsRepository();
    biometric = _FakeBiometricAuthService();
    when(
      () => settingsRepo.seedDefaultsIfNeeded(),
    ).thenAnswer((_) async => const Result.success(null));
    when(() => settingsRepo.saveSettings(any())).thenAnswer(
      (i) async => Result.success(i.positionalArguments.first as AppSettings),
    );
  });

  Future<SettingsCubit> pumpGate(
    WidgetTester tester, {
    required bool biometricEnabled,
  }) async {
    when(() => settingsRepo.watchSettings()).thenAnswer(
      (_) => Stream.value(
        AppSettings(biometricLockEnabled: biometricEnabled),
      ),
    );
    final cubit = SettingsCubit(settingsRepo)..initialize();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider<SettingsCubit>.value(
          value: cubit,
          child: BiometricGate(
            authService: biometric,
            child: const Scaffold(
              body: Text('Protected Home'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    return cubit;
  }

  void backgroundApp(WidgetTester tester) {
    // paused/hidden disables frames — resume again before pump.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  void foregroundApp(WidgetTester tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  testWidgets(
    'backgrounding re-locks when biometric is enabled; Unlock works again',
    (tester) async {
      biometric.nextResult = true;
      await pumpGate(tester, biometricEnabled: true);

      // Auto-unlock on first frame succeeds → content visible
      expect(find.text('Protected Home'), findsOneWidget);
      expect(find.text('ACORO is locked'), findsNothing);

      // Fail subsequent auth so resume auto-prompt leaves the lock screen up.
      biometric.nextResult = false;
      backgroundApp(tester);
      foregroundApp(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('ACORO is locked'), findsOneWidget);
      expect(find.text('Protected Home'), findsNothing);

      biometric.nextResult = true;
      await tester.tap(find.byKey(const Key('biometric_unlock_button')));
      await tester.pumpAndSettle();

      expect(find.text('Protected Home'), findsOneWidget);
      expect(find.text('ACORO is locked'), findsNothing);
    },
  );

  testWidgets('hidden lifecycle also re-locks when biometric is enabled', (
    tester,
  ) async {
    biometric.nextResult = true;
    await pumpGate(tester, biometricEnabled: true);
    expect(find.text('Protected Home'), findsOneWidget);

    biometric.nextResult = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    // Re-enable frames without going through full resume auto-path first:
    // hidden → inactive → resumed still triggers re-lock from hidden.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('ACORO is locked'), findsOneWidget);
  });

  testWidgets('backgrounding does not lock when biometric is disabled', (
    tester,
  ) async {
    await pumpGate(tester, biometricEnabled: false);
    expect(find.text('Protected Home'), findsOneWidget);

    backgroundApp(tester);
    foregroundApp(tester);
    await tester.pump();

    expect(find.text('Protected Home'), findsOneWidget);
    expect(find.text('ACORO is locked'), findsNothing);
    expect(biometric.authenticateCalls, 0);
  });
}
