// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEvent()';
}


}

/// @nodoc
class $AccountEventCopyWith<$Res>  {
$AccountEventCopyWith(AccountEvent _, $Res Function(AccountEvent) __);
}


/// Adds pattern-matching-related methods to [AccountEvent].
extension AccountEventPatterns on AccountEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( AccountStarted value)?  started,TResult Function( AccountSelected value)?  selected,TResult Function( AccountCreated value)?  created,TResult Function( AccountUpdated value)?  updated,TResult Function( AccountArchived value)?  archived,TResult Function( AccountUnarchived value)?  unarchived,TResult Function( AccountDeleted value)?  deleted,required TResult orElse(),}){
final _that = this;
switch (_that) {
case AccountStarted() when started != null:
return started(_that);case AccountSelected() when selected != null:
return selected(_that);case AccountCreated() when created != null:
return created(_that);case AccountUpdated() when updated != null:
return updated(_that);case AccountArchived() when archived != null:
return archived(_that);case AccountUnarchived() when unarchived != null:
return unarchived(_that);case AccountDeleted() when deleted != null:
return deleted(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( AccountStarted value)  started,required TResult Function( AccountSelected value)  selected,required TResult Function( AccountCreated value)  created,required TResult Function( AccountUpdated value)  updated,required TResult Function( AccountArchived value)  archived,required TResult Function( AccountUnarchived value)  unarchived,required TResult Function( AccountDeleted value)  deleted,}){
final _that = this;
switch (_that) {
case AccountStarted():
return started(_that);case AccountSelected():
return selected(_that);case AccountCreated():
return created(_that);case AccountUpdated():
return updated(_that);case AccountArchived():
return archived(_that);case AccountUnarchived():
return unarchived(_that);case AccountDeleted():
return deleted(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( AccountStarted value)?  started,TResult? Function( AccountSelected value)?  selected,TResult? Function( AccountCreated value)?  created,TResult? Function( AccountUpdated value)?  updated,TResult? Function( AccountArchived value)?  archived,TResult? Function( AccountUnarchived value)?  unarchived,TResult? Function( AccountDeleted value)?  deleted,}){
final _that = this;
switch (_that) {
case AccountStarted() when started != null:
return started(_that);case AccountSelected() when selected != null:
return selected(_that);case AccountCreated() when created != null:
return created(_that);case AccountUpdated() when updated != null:
return updated(_that);case AccountArchived() when archived != null:
return archived(_that);case AccountUnarchived() when unarchived != null:
return unarchived(_that);case AccountDeleted() when deleted != null:
return deleted(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  started,TResult Function( String? accountId)?  selected,TResult Function( String name,  AccountType type,  Money initialBalance,  Money? creditLimit,  int colorValue,  String iconKey,  bool includeInNetWorth)?  created,TResult Function( Account account)?  updated,TResult Function( String accountId)?  archived,TResult Function( String accountId)?  unarchived,TResult Function( String accountId)?  deleted,required TResult orElse(),}) {final _that = this;
switch (_that) {
case AccountStarted() when started != null:
return started();case AccountSelected() when selected != null:
return selected(_that.accountId);case AccountCreated() when created != null:
return created(_that.name,_that.type,_that.initialBalance,_that.creditLimit,_that.colorValue,_that.iconKey,_that.includeInNetWorth);case AccountUpdated() when updated != null:
return updated(_that.account);case AccountArchived() when archived != null:
return archived(_that.accountId);case AccountUnarchived() when unarchived != null:
return unarchived(_that.accountId);case AccountDeleted() when deleted != null:
return deleted(_that.accountId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  started,required TResult Function( String? accountId)  selected,required TResult Function( String name,  AccountType type,  Money initialBalance,  Money? creditLimit,  int colorValue,  String iconKey,  bool includeInNetWorth)  created,required TResult Function( Account account)  updated,required TResult Function( String accountId)  archived,required TResult Function( String accountId)  unarchived,required TResult Function( String accountId)  deleted,}) {final _that = this;
switch (_that) {
case AccountStarted():
return started();case AccountSelected():
return selected(_that.accountId);case AccountCreated():
return created(_that.name,_that.type,_that.initialBalance,_that.creditLimit,_that.colorValue,_that.iconKey,_that.includeInNetWorth);case AccountUpdated():
return updated(_that.account);case AccountArchived():
return archived(_that.accountId);case AccountUnarchived():
return unarchived(_that.accountId);case AccountDeleted():
return deleted(_that.accountId);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  started,TResult? Function( String? accountId)?  selected,TResult? Function( String name,  AccountType type,  Money initialBalance,  Money? creditLimit,  int colorValue,  String iconKey,  bool includeInNetWorth)?  created,TResult? Function( Account account)?  updated,TResult? Function( String accountId)?  archived,TResult? Function( String accountId)?  unarchived,TResult? Function( String accountId)?  deleted,}) {final _that = this;
switch (_that) {
case AccountStarted() when started != null:
return started();case AccountSelected() when selected != null:
return selected(_that.accountId);case AccountCreated() when created != null:
return created(_that.name,_that.type,_that.initialBalance,_that.creditLimit,_that.colorValue,_that.iconKey,_that.includeInNetWorth);case AccountUpdated() when updated != null:
return updated(_that.account);case AccountArchived() when archived != null:
return archived(_that.accountId);case AccountUnarchived() when unarchived != null:
return unarchived(_that.accountId);case AccountDeleted() when deleted != null:
return deleted(_that.accountId);case _:
  return null;

}
}

}

/// @nodoc


class AccountStarted implements AccountEvent {
  const AccountStarted();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountStarted);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AccountEvent.started()';
}


}




/// @nodoc


class AccountSelected implements AccountEvent {
  const AccountSelected(this.accountId);
  

 final  String? accountId;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountSelectedCopyWith<AccountSelected> get copyWith => _$AccountSelectedCopyWithImpl<AccountSelected>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountSelected&&(identical(other.accountId, accountId) || other.accountId == accountId));
}


@override
int get hashCode => Object.hash(runtimeType,accountId);

@override
String toString() {
  return 'AccountEvent.selected(accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class $AccountSelectedCopyWith<$Res> implements $AccountEventCopyWith<$Res> {
  factory $AccountSelectedCopyWith(AccountSelected value, $Res Function(AccountSelected) _then) = _$AccountSelectedCopyWithImpl;
@useResult
$Res call({
 String? accountId
});




}
/// @nodoc
class _$AccountSelectedCopyWithImpl<$Res>
    implements $AccountSelectedCopyWith<$Res> {
  _$AccountSelectedCopyWithImpl(this._self, this._then);

  final AccountSelected _self;
  final $Res Function(AccountSelected) _then;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? accountId = freezed,}) {
  return _then(AccountSelected(
freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class AccountCreated implements AccountEvent {
  const AccountCreated({required this.name, required this.type, required this.initialBalance, this.creditLimit, this.colorValue = 0xFF0F766E, this.iconKey = 'account_balance_wallet', this.includeInNetWorth = true});
  

 final  String name;
 final  AccountType type;
 final  Money initialBalance;
 final  Money? creditLimit;
@JsonKey() final  int colorValue;
@JsonKey() final  String iconKey;
@JsonKey() final  bool includeInNetWorth;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountCreatedCopyWith<AccountCreated> get copyWith => _$AccountCreatedCopyWithImpl<AccountCreated>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountCreated&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type)&&(identical(other.initialBalance, initialBalance) || other.initialBalance == initialBalance)&&(identical(other.creditLimit, creditLimit) || other.creditLimit == creditLimit)&&(identical(other.colorValue, colorValue) || other.colorValue == colorValue)&&(identical(other.iconKey, iconKey) || other.iconKey == iconKey)&&(identical(other.includeInNetWorth, includeInNetWorth) || other.includeInNetWorth == includeInNetWorth));
}


@override
int get hashCode => Object.hash(runtimeType,name,type,initialBalance,creditLimit,colorValue,iconKey,includeInNetWorth);

@override
String toString() {
  return 'AccountEvent.created(name: $name, type: $type, initialBalance: $initialBalance, creditLimit: $creditLimit, colorValue: $colorValue, iconKey: $iconKey, includeInNetWorth: $includeInNetWorth)';
}


}

/// @nodoc
abstract mixin class $AccountCreatedCopyWith<$Res> implements $AccountEventCopyWith<$Res> {
  factory $AccountCreatedCopyWith(AccountCreated value, $Res Function(AccountCreated) _then) = _$AccountCreatedCopyWithImpl;
@useResult
$Res call({
 String name, AccountType type, Money initialBalance, Money? creditLimit, int colorValue, String iconKey, bool includeInNetWorth
});


$MoneyCopyWith<$Res> get initialBalance;$MoneyCopyWith<$Res>? get creditLimit;

}
/// @nodoc
class _$AccountCreatedCopyWithImpl<$Res>
    implements $AccountCreatedCopyWith<$Res> {
  _$AccountCreatedCopyWithImpl(this._self, this._then);

  final AccountCreated _self;
  final $Res Function(AccountCreated) _then;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? name = null,Object? type = null,Object? initialBalance = null,Object? creditLimit = freezed,Object? colorValue = null,Object? iconKey = null,Object? includeInNetWorth = null,}) {
  return _then(AccountCreated(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as AccountType,initialBalance: null == initialBalance ? _self.initialBalance : initialBalance // ignore: cast_nullable_to_non_nullable
as Money,creditLimit: freezed == creditLimit ? _self.creditLimit : creditLimit // ignore: cast_nullable_to_non_nullable
as Money?,colorValue: null == colorValue ? _self.colorValue : colorValue // ignore: cast_nullable_to_non_nullable
as int,iconKey: null == iconKey ? _self.iconKey : iconKey // ignore: cast_nullable_to_non_nullable
as String,includeInNetWorth: null == includeInNetWorth ? _self.includeInNetWorth : includeInNetWorth // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MoneyCopyWith<$Res> get initialBalance {
  
  return $MoneyCopyWith<$Res>(_self.initialBalance, (value) {
    return _then(_self.copyWith(initialBalance: value));
  });
}/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MoneyCopyWith<$Res>? get creditLimit {
    if (_self.creditLimit == null) {
    return null;
  }

  return $MoneyCopyWith<$Res>(_self.creditLimit!, (value) {
    return _then(_self.copyWith(creditLimit: value));
  });
}
}

/// @nodoc


class AccountUpdated implements AccountEvent {
  const AccountUpdated(this.account);
  

 final  Account account;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountUpdatedCopyWith<AccountUpdated> get copyWith => _$AccountUpdatedCopyWithImpl<AccountUpdated>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountUpdated&&(identical(other.account, account) || other.account == account));
}


@override
int get hashCode => Object.hash(runtimeType,account);

@override
String toString() {
  return 'AccountEvent.updated(account: $account)';
}


}

/// @nodoc
abstract mixin class $AccountUpdatedCopyWith<$Res> implements $AccountEventCopyWith<$Res> {
  factory $AccountUpdatedCopyWith(AccountUpdated value, $Res Function(AccountUpdated) _then) = _$AccountUpdatedCopyWithImpl;
@useResult
$Res call({
 Account account
});


$AccountCopyWith<$Res> get account;

}
/// @nodoc
class _$AccountUpdatedCopyWithImpl<$Res>
    implements $AccountUpdatedCopyWith<$Res> {
  _$AccountUpdatedCopyWithImpl(this._self, this._then);

  final AccountUpdated _self;
  final $Res Function(AccountUpdated) _then;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? account = null,}) {
  return _then(AccountUpdated(
null == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as Account,
  ));
}

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccountCopyWith<$Res> get account {
  
  return $AccountCopyWith<$Res>(_self.account, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}

/// @nodoc


class AccountArchived implements AccountEvent {
  const AccountArchived(this.accountId);
  

 final  String accountId;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountArchivedCopyWith<AccountArchived> get copyWith => _$AccountArchivedCopyWithImpl<AccountArchived>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountArchived&&(identical(other.accountId, accountId) || other.accountId == accountId));
}


@override
int get hashCode => Object.hash(runtimeType,accountId);

@override
String toString() {
  return 'AccountEvent.archived(accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class $AccountArchivedCopyWith<$Res> implements $AccountEventCopyWith<$Res> {
  factory $AccountArchivedCopyWith(AccountArchived value, $Res Function(AccountArchived) _then) = _$AccountArchivedCopyWithImpl;
@useResult
$Res call({
 String accountId
});




}
/// @nodoc
class _$AccountArchivedCopyWithImpl<$Res>
    implements $AccountArchivedCopyWith<$Res> {
  _$AccountArchivedCopyWithImpl(this._self, this._then);

  final AccountArchived _self;
  final $Res Function(AccountArchived) _then;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? accountId = null,}) {
  return _then(AccountArchived(
null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class AccountUnarchived implements AccountEvent {
  const AccountUnarchived(this.accountId);
  

 final  String accountId;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountUnarchivedCopyWith<AccountUnarchived> get copyWith => _$AccountUnarchivedCopyWithImpl<AccountUnarchived>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountUnarchived&&(identical(other.accountId, accountId) || other.accountId == accountId));
}


@override
int get hashCode => Object.hash(runtimeType,accountId);

@override
String toString() {
  return 'AccountEvent.unarchived(accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class $AccountUnarchivedCopyWith<$Res> implements $AccountEventCopyWith<$Res> {
  factory $AccountUnarchivedCopyWith(AccountUnarchived value, $Res Function(AccountUnarchived) _then) = _$AccountUnarchivedCopyWithImpl;
@useResult
$Res call({
 String accountId
});




}
/// @nodoc
class _$AccountUnarchivedCopyWithImpl<$Res>
    implements $AccountUnarchivedCopyWith<$Res> {
  _$AccountUnarchivedCopyWithImpl(this._self, this._then);

  final AccountUnarchived _self;
  final $Res Function(AccountUnarchived) _then;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? accountId = null,}) {
  return _then(AccountUnarchived(
null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class AccountDeleted implements AccountEvent {
  const AccountDeleted(this.accountId);
  

 final  String accountId;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountDeletedCopyWith<AccountDeleted> get copyWith => _$AccountDeletedCopyWithImpl<AccountDeleted>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountDeleted&&(identical(other.accountId, accountId) || other.accountId == accountId));
}


@override
int get hashCode => Object.hash(runtimeType,accountId);

@override
String toString() {
  return 'AccountEvent.deleted(accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class $AccountDeletedCopyWith<$Res> implements $AccountEventCopyWith<$Res> {
  factory $AccountDeletedCopyWith(AccountDeleted value, $Res Function(AccountDeleted) _then) = _$AccountDeletedCopyWithImpl;
@useResult
$Res call({
 String accountId
});




}
/// @nodoc
class _$AccountDeletedCopyWithImpl<$Res>
    implements $AccountDeletedCopyWith<$Res> {
  _$AccountDeletedCopyWithImpl(this._self, this._then);

  final AccountDeleted _self;
  final $Res Function(AccountDeleted) _then;

/// Create a copy of AccountEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? accountId = null,}) {
  return _then(AccountDeleted(
null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
