// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppSettings {

 String get primaryCurrencyCode; bool get biometricLockEnabled; bool get hasCompletedFirstRun;/// When true, app uses [ThemeMode.dark]; otherwise light.
 bool get darkModeEnabled; DateTime? get lastBackupAt; String? get backupSecretHex;
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsCopyWith<AppSettings> get copyWith => _$AppSettingsCopyWithImpl<AppSettings>(this as AppSettings, _$identity);

  /// Serializes this AppSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettings&&(identical(other.primaryCurrencyCode, primaryCurrencyCode) || other.primaryCurrencyCode == primaryCurrencyCode)&&(identical(other.biometricLockEnabled, biometricLockEnabled) || other.biometricLockEnabled == biometricLockEnabled)&&(identical(other.hasCompletedFirstRun, hasCompletedFirstRun) || other.hasCompletedFirstRun == hasCompletedFirstRun)&&(identical(other.darkModeEnabled, darkModeEnabled) || other.darkModeEnabled == darkModeEnabled)&&(identical(other.lastBackupAt, lastBackupAt) || other.lastBackupAt == lastBackupAt)&&(identical(other.backupSecretHex, backupSecretHex) || other.backupSecretHex == backupSecretHex));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,primaryCurrencyCode,biometricLockEnabled,hasCompletedFirstRun,darkModeEnabled,lastBackupAt,backupSecretHex);

@override
String toString() {
  return 'AppSettings(primaryCurrencyCode: $primaryCurrencyCode, biometricLockEnabled: $biometricLockEnabled, hasCompletedFirstRun: $hasCompletedFirstRun, darkModeEnabled: $darkModeEnabled, lastBackupAt: $lastBackupAt, backupSecretHex: $backupSecretHex)';
}


}

/// @nodoc
abstract mixin class $AppSettingsCopyWith<$Res>  {
  factory $AppSettingsCopyWith(AppSettings value, $Res Function(AppSettings) _then) = _$AppSettingsCopyWithImpl;
@useResult
$Res call({
 String primaryCurrencyCode, bool biometricLockEnabled, bool hasCompletedFirstRun, bool darkModeEnabled, DateTime? lastBackupAt, String? backupSecretHex
});




}
/// @nodoc
class _$AppSettingsCopyWithImpl<$Res>
    implements $AppSettingsCopyWith<$Res> {
  _$AppSettingsCopyWithImpl(this._self, this._then);

  final AppSettings _self;
  final $Res Function(AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? primaryCurrencyCode = null,Object? biometricLockEnabled = null,Object? hasCompletedFirstRun = null,Object? darkModeEnabled = null,Object? lastBackupAt = freezed,Object? backupSecretHex = freezed,}) {
  return _then(_self.copyWith(
primaryCurrencyCode: null == primaryCurrencyCode ? _self.primaryCurrencyCode : primaryCurrencyCode // ignore: cast_nullable_to_non_nullable
as String,biometricLockEnabled: null == biometricLockEnabled ? _self.biometricLockEnabled : biometricLockEnabled // ignore: cast_nullable_to_non_nullable
as bool,hasCompletedFirstRun: null == hasCompletedFirstRun ? _self.hasCompletedFirstRun : hasCompletedFirstRun // ignore: cast_nullable_to_non_nullable
as bool,darkModeEnabled: null == darkModeEnabled ? _self.darkModeEnabled : darkModeEnabled // ignore: cast_nullable_to_non_nullable
as bool,lastBackupAt: freezed == lastBackupAt ? _self.lastBackupAt : lastBackupAt // ignore: cast_nullable_to_non_nullable
as DateTime?,backupSecretHex: freezed == backupSecretHex ? _self.backupSecretHex : backupSecretHex // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppSettings].
extension AppSettingsPatterns on AppSettings {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String primaryCurrencyCode,  bool biometricLockEnabled,  bool hasCompletedFirstRun,  bool darkModeEnabled,  DateTime? lastBackupAt,  String? backupSecretHex)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.primaryCurrencyCode,_that.biometricLockEnabled,_that.hasCompletedFirstRun,_that.darkModeEnabled,_that.lastBackupAt,_that.backupSecretHex);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String primaryCurrencyCode,  bool biometricLockEnabled,  bool hasCompletedFirstRun,  bool darkModeEnabled,  DateTime? lastBackupAt,  String? backupSecretHex)  $default,) {final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that.primaryCurrencyCode,_that.biometricLockEnabled,_that.hasCompletedFirstRun,_that.darkModeEnabled,_that.lastBackupAt,_that.backupSecretHex);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String primaryCurrencyCode,  bool biometricLockEnabled,  bool hasCompletedFirstRun,  bool darkModeEnabled,  DateTime? lastBackupAt,  String? backupSecretHex)?  $default,) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.primaryCurrencyCode,_that.biometricLockEnabled,_that.hasCompletedFirstRun,_that.darkModeEnabled,_that.lastBackupAt,_that.backupSecretHex);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppSettings extends AppSettings {
  const _AppSettings({this.primaryCurrencyCode = 'USD', this.biometricLockEnabled = false, this.hasCompletedFirstRun = false, this.darkModeEnabled = false, this.lastBackupAt, this.backupSecretHex}): super._();
  factory _AppSettings.fromJson(Map<String, dynamic> json) => _$AppSettingsFromJson(json);

@override@JsonKey() final  String primaryCurrencyCode;
@override@JsonKey() final  bool biometricLockEnabled;
@override@JsonKey() final  bool hasCompletedFirstRun;
/// When true, app uses [ThemeMode.dark]; otherwise light.
@override@JsonKey() final  bool darkModeEnabled;
@override final  DateTime? lastBackupAt;
@override final  String? backupSecretHex;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsCopyWith<_AppSettings> get copyWith => __$AppSettingsCopyWithImpl<_AppSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettings&&(identical(other.primaryCurrencyCode, primaryCurrencyCode) || other.primaryCurrencyCode == primaryCurrencyCode)&&(identical(other.biometricLockEnabled, biometricLockEnabled) || other.biometricLockEnabled == biometricLockEnabled)&&(identical(other.hasCompletedFirstRun, hasCompletedFirstRun) || other.hasCompletedFirstRun == hasCompletedFirstRun)&&(identical(other.darkModeEnabled, darkModeEnabled) || other.darkModeEnabled == darkModeEnabled)&&(identical(other.lastBackupAt, lastBackupAt) || other.lastBackupAt == lastBackupAt)&&(identical(other.backupSecretHex, backupSecretHex) || other.backupSecretHex == backupSecretHex));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,primaryCurrencyCode,biometricLockEnabled,hasCompletedFirstRun,darkModeEnabled,lastBackupAt,backupSecretHex);

@override
String toString() {
  return 'AppSettings(primaryCurrencyCode: $primaryCurrencyCode, biometricLockEnabled: $biometricLockEnabled, hasCompletedFirstRun: $hasCompletedFirstRun, darkModeEnabled: $darkModeEnabled, lastBackupAt: $lastBackupAt, backupSecretHex: $backupSecretHex)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsCopyWith<$Res> implements $AppSettingsCopyWith<$Res> {
  factory _$AppSettingsCopyWith(_AppSettings value, $Res Function(_AppSettings) _then) = __$AppSettingsCopyWithImpl;
@override @useResult
$Res call({
 String primaryCurrencyCode, bool biometricLockEnabled, bool hasCompletedFirstRun, bool darkModeEnabled, DateTime? lastBackupAt, String? backupSecretHex
});




}
/// @nodoc
class __$AppSettingsCopyWithImpl<$Res>
    implements _$AppSettingsCopyWith<$Res> {
  __$AppSettingsCopyWithImpl(this._self, this._then);

  final _AppSettings _self;
  final $Res Function(_AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? primaryCurrencyCode = null,Object? biometricLockEnabled = null,Object? hasCompletedFirstRun = null,Object? darkModeEnabled = null,Object? lastBackupAt = freezed,Object? backupSecretHex = freezed,}) {
  return _then(_AppSettings(
primaryCurrencyCode: null == primaryCurrencyCode ? _self.primaryCurrencyCode : primaryCurrencyCode // ignore: cast_nullable_to_non_nullable
as String,biometricLockEnabled: null == biometricLockEnabled ? _self.biometricLockEnabled : biometricLockEnabled // ignore: cast_nullable_to_non_nullable
as bool,hasCompletedFirstRun: null == hasCompletedFirstRun ? _self.hasCompletedFirstRun : hasCompletedFirstRun // ignore: cast_nullable_to_non_nullable
as bool,darkModeEnabled: null == darkModeEnabled ? _self.darkModeEnabled : darkModeEnabled // ignore: cast_nullable_to_non_nullable
as bool,lastBackupAt: freezed == lastBackupAt ? _self.lastBackupAt : lastBackupAt // ignore: cast_nullable_to_non_nullable
as DateTime?,backupSecretHex: freezed == backupSecretHex ? _self.backupSecretHex : backupSecretHex // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
