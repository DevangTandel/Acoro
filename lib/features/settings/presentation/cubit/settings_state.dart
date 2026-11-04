import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:ispend/features/settings/domain/entities/app_settings.dart';
import 'package:ispend/features/settings/domain/entities/user_profile.dart';

part 'settings_state.freezed.dart';

enum SettingsStatus { initial, loading, loaded, failure }

@freezed
abstract class SettingsState with _$SettingsState {
  const SettingsState._();

  const factory SettingsState({
    @Default(SettingsStatus.initial) SettingsStatus status,
    @Default(UserProfile.defaults) UserProfile profile,
    @Default(AppSettings.defaults) AppSettings settings,
    String? errorMessage,
  }) = _SettingsState;
}
