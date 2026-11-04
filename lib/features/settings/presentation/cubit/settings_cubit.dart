import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';
import 'package:ispend/features/settings/domain/repositories/settings_repository.dart';
import 'package:ispend/features/settings/presentation/cubit/settings_state.dart';

@injectable
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repository) : super(const SettingsState());

  final SettingsRepository _repository;
  StreamSubscription<UserProfile>? _profileSub;
  StreamSubscription<AppSettings>? _settingsSub;

  Future<void> initialize() async {
    emit(state.copyWith(status: SettingsStatus.loading, errorMessage: null));

    final seedResult = await _repository.seedDefaultsIfNeeded();
    if (seedResult.isFailure) {
      emit(
        state.copyWith(
          status: SettingsStatus.failure,
          errorMessage: seedResult.failureOrNull?.message,
        ),
      );
      return;
    }

    await _profileSub?.cancel();
    await _settingsSub?.cancel();

    _profileSub = _repository.watchProfile().listen(
      (profile) {
        emit(
          state.copyWith(
            status: SettingsStatus.loaded,
            profile: profile,
            errorMessage: null,
          ),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            status: SettingsStatus.failure,
            errorMessage: error.toString(),
          ),
        );
      },
    );

    _settingsSub = _repository.watchSettings().listen(
      (settings) {
        emit(
          state.copyWith(
            status: SettingsStatus.loaded,
            settings: settings,
            errorMessage: null,
          ),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            status: SettingsStatus.failure,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  Future<bool> updateProfile({
    required String displayName,
    required String email,
  }) async {
    final profile = state.profile.copyWith(
      displayName: displayName.trim(),
      email: email.trim(),
    );
    final result = await _repository.saveProfile(profile);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: SettingsStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  Future<bool> setPrimaryCurrency(String currencyCode) async {
    final updated =
        state.settings.copyWith(primaryCurrencyCode: currencyCode);
    final result = await _repository.saveSettings(updated);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: SettingsStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  Future<bool> setBiometricLock(bool enabled) async {
    final updated =
        state.settings.copyWith(biometricLockEnabled: enabled);
    final result = await _repository.saveSettings(updated);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: SettingsStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  Future<bool> markBackupCompleted(DateTime at) async {
    final updated = state.settings.copyWith(lastBackupAt: at);
    final result = await _repository.saveSettings(updated);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: SettingsStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  Future<bool> saveSettings(AppSettings settings) async {
    final result = await _repository.saveSettings(settings);
    return result.fold(
      onSuccess: (_) => true,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: SettingsStatus.failure,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
    );
  }

  @override
  Future<void> close() async {
    await _profileSub?.cancel();
    await _settingsSub?.cancel();
    return super.close();
  }
}
