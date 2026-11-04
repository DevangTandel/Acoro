// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transaction_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TransactionEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'TransactionEvent()';
}


}

/// @nodoc
class $TransactionEventCopyWith<$Res>  {
$TransactionEventCopyWith(TransactionEvent _, $Res Function(TransactionEvent) __);
}


/// Adds pattern-matching-related methods to [TransactionEvent].
extension TransactionEventPatterns on TransactionEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( TransactionStarted value)?  started,TResult Function( TransactionSelected value)?  selected,TResult Function( TransactionFilterChanged value)?  filterChanged,TResult Function( TransactionSearchQueryChanged value)?  searchQueryChanged,TResult Function( TransactionTypeFilterChanged value)?  typeFilterChanged,TResult Function( TransactionAccountFilterChanged value)?  accountFilterChanged,TResult Function( TransactionCategoryFilterChanged value)?  categoryFilterChanged,TResult Function( TransactionCreated value)?  created,TResult Function( TransactionUpdated value)?  updated,TResult Function( TransactionDeleted value)?  deleted,required TResult orElse(),}){
final _that = this;
switch (_that) {
case TransactionStarted() when started != null:
return started(_that);case TransactionSelected() when selected != null:
return selected(_that);case TransactionFilterChanged() when filterChanged != null:
return filterChanged(_that);case TransactionSearchQueryChanged() when searchQueryChanged != null:
return searchQueryChanged(_that);case TransactionTypeFilterChanged() when typeFilterChanged != null:
return typeFilterChanged(_that);case TransactionAccountFilterChanged() when accountFilterChanged != null:
return accountFilterChanged(_that);case TransactionCategoryFilterChanged() when categoryFilterChanged != null:
return categoryFilterChanged(_that);case TransactionCreated() when created != null:
return created(_that);case TransactionUpdated() when updated != null:
return updated(_that);case TransactionDeleted() when deleted != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( TransactionStarted value)  started,required TResult Function( TransactionSelected value)  selected,required TResult Function( TransactionFilterChanged value)  filterChanged,required TResult Function( TransactionSearchQueryChanged value)  searchQueryChanged,required TResult Function( TransactionTypeFilterChanged value)  typeFilterChanged,required TResult Function( TransactionAccountFilterChanged value)  accountFilterChanged,required TResult Function( TransactionCategoryFilterChanged value)  categoryFilterChanged,required TResult Function( TransactionCreated value)  created,required TResult Function( TransactionUpdated value)  updated,required TResult Function( TransactionDeleted value)  deleted,}){
final _that = this;
switch (_that) {
case TransactionStarted():
return started(_that);case TransactionSelected():
return selected(_that);case TransactionFilterChanged():
return filterChanged(_that);case TransactionSearchQueryChanged():
return searchQueryChanged(_that);case TransactionTypeFilterChanged():
return typeFilterChanged(_that);case TransactionAccountFilterChanged():
return accountFilterChanged(_that);case TransactionCategoryFilterChanged():
return categoryFilterChanged(_that);case TransactionCreated():
return created(_that);case TransactionUpdated():
return updated(_that);case TransactionDeleted():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( TransactionStarted value)?  started,TResult? Function( TransactionSelected value)?  selected,TResult? Function( TransactionFilterChanged value)?  filterChanged,TResult? Function( TransactionSearchQueryChanged value)?  searchQueryChanged,TResult? Function( TransactionTypeFilterChanged value)?  typeFilterChanged,TResult? Function( TransactionAccountFilterChanged value)?  accountFilterChanged,TResult? Function( TransactionCategoryFilterChanged value)?  categoryFilterChanged,TResult? Function( TransactionCreated value)?  created,TResult? Function( TransactionUpdated value)?  updated,TResult? Function( TransactionDeleted value)?  deleted,}){
final _that = this;
switch (_that) {
case TransactionStarted() when started != null:
return started(_that);case TransactionSelected() when selected != null:
return selected(_that);case TransactionFilterChanged() when filterChanged != null:
return filterChanged(_that);case TransactionSearchQueryChanged() when searchQueryChanged != null:
return searchQueryChanged(_that);case TransactionTypeFilterChanged() when typeFilterChanged != null:
return typeFilterChanged(_that);case TransactionAccountFilterChanged() when accountFilterChanged != null:
return accountFilterChanged(_that);case TransactionCategoryFilterChanged() when categoryFilterChanged != null:
return categoryFilterChanged(_that);case TransactionCreated() when created != null:
return created(_that);case TransactionUpdated() when updated != null:
return updated(_that);case TransactionDeleted() when deleted != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  started,TResult Function( String? transactionId)?  selected,TResult Function( TransactionFilter filter)?  filterChanged,TResult Function( String query)?  searchQueryChanged,TResult Function( TransactionType? type)?  typeFilterChanged,TResult Function( String? accountId)?  accountFilterChanged,TResult Function( String? categoryId)?  categoryFilterChanged,TResult Function( String title,  TransactionType type,  Money amount,  String accountId,  String? destinationAccountId,  String? categoryId,  String? note,  List<String> tags,  String? receiptPath,  bool isRecurring,  RecurrenceFrequency? recurrenceFrequency,  DateTime occurredAt)?  created,TResult Function( TransactionEntity transaction)?  updated,TResult Function( String transactionId)?  deleted,required TResult orElse(),}) {final _that = this;
switch (_that) {
case TransactionStarted() when started != null:
return started();case TransactionSelected() when selected != null:
return selected(_that.transactionId);case TransactionFilterChanged() when filterChanged != null:
return filterChanged(_that.filter);case TransactionSearchQueryChanged() when searchQueryChanged != null:
return searchQueryChanged(_that.query);case TransactionTypeFilterChanged() when typeFilterChanged != null:
return typeFilterChanged(_that.type);case TransactionAccountFilterChanged() when accountFilterChanged != null:
return accountFilterChanged(_that.accountId);case TransactionCategoryFilterChanged() when categoryFilterChanged != null:
return categoryFilterChanged(_that.categoryId);case TransactionCreated() when created != null:
return created(_that.title,_that.type,_that.amount,_that.accountId,_that.destinationAccountId,_that.categoryId,_that.note,_that.tags,_that.receiptPath,_that.isRecurring,_that.recurrenceFrequency,_that.occurredAt);case TransactionUpdated() when updated != null:
return updated(_that.transaction);case TransactionDeleted() when deleted != null:
return deleted(_that.transactionId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  started,required TResult Function( String? transactionId)  selected,required TResult Function( TransactionFilter filter)  filterChanged,required TResult Function( String query)  searchQueryChanged,required TResult Function( TransactionType? type)  typeFilterChanged,required TResult Function( String? accountId)  accountFilterChanged,required TResult Function( String? categoryId)  categoryFilterChanged,required TResult Function( String title,  TransactionType type,  Money amount,  String accountId,  String? destinationAccountId,  String? categoryId,  String? note,  List<String> tags,  String? receiptPath,  bool isRecurring,  RecurrenceFrequency? recurrenceFrequency,  DateTime occurredAt)  created,required TResult Function( TransactionEntity transaction)  updated,required TResult Function( String transactionId)  deleted,}) {final _that = this;
switch (_that) {
case TransactionStarted():
return started();case TransactionSelected():
return selected(_that.transactionId);case TransactionFilterChanged():
return filterChanged(_that.filter);case TransactionSearchQueryChanged():
return searchQueryChanged(_that.query);case TransactionTypeFilterChanged():
return typeFilterChanged(_that.type);case TransactionAccountFilterChanged():
return accountFilterChanged(_that.accountId);case TransactionCategoryFilterChanged():
return categoryFilterChanged(_that.categoryId);case TransactionCreated():
return created(_that.title,_that.type,_that.amount,_that.accountId,_that.destinationAccountId,_that.categoryId,_that.note,_that.tags,_that.receiptPath,_that.isRecurring,_that.recurrenceFrequency,_that.occurredAt);case TransactionUpdated():
return updated(_that.transaction);case TransactionDeleted():
return deleted(_that.transactionId);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  started,TResult? Function( String? transactionId)?  selected,TResult? Function( TransactionFilter filter)?  filterChanged,TResult? Function( String query)?  searchQueryChanged,TResult? Function( TransactionType? type)?  typeFilterChanged,TResult? Function( String? accountId)?  accountFilterChanged,TResult? Function( String? categoryId)?  categoryFilterChanged,TResult? Function( String title,  TransactionType type,  Money amount,  String accountId,  String? destinationAccountId,  String? categoryId,  String? note,  List<String> tags,  String? receiptPath,  bool isRecurring,  RecurrenceFrequency? recurrenceFrequency,  DateTime occurredAt)?  created,TResult? Function( TransactionEntity transaction)?  updated,TResult? Function( String transactionId)?  deleted,}) {final _that = this;
switch (_that) {
case TransactionStarted() when started != null:
return started();case TransactionSelected() when selected != null:
return selected(_that.transactionId);case TransactionFilterChanged() when filterChanged != null:
return filterChanged(_that.filter);case TransactionSearchQueryChanged() when searchQueryChanged != null:
return searchQueryChanged(_that.query);case TransactionTypeFilterChanged() when typeFilterChanged != null:
return typeFilterChanged(_that.type);case TransactionAccountFilterChanged() when accountFilterChanged != null:
return accountFilterChanged(_that.accountId);case TransactionCategoryFilterChanged() when categoryFilterChanged != null:
return categoryFilterChanged(_that.categoryId);case TransactionCreated() when created != null:
return created(_that.title,_that.type,_that.amount,_that.accountId,_that.destinationAccountId,_that.categoryId,_that.note,_that.tags,_that.receiptPath,_that.isRecurring,_that.recurrenceFrequency,_that.occurredAt);case TransactionUpdated() when updated != null:
return updated(_that.transaction);case TransactionDeleted() when deleted != null:
return deleted(_that.transactionId);case _:
  return null;

}
}

}

/// @nodoc


class TransactionStarted implements TransactionEvent {
  const TransactionStarted();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionStarted);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'TransactionEvent.started()';
}


}




/// @nodoc


class TransactionSelected implements TransactionEvent {
  const TransactionSelected(this.transactionId);
  

 final  String? transactionId;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionSelectedCopyWith<TransactionSelected> get copyWith => _$TransactionSelectedCopyWithImpl<TransactionSelected>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionSelected&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId));
}


@override
int get hashCode => Object.hash(runtimeType,transactionId);

@override
String toString() {
  return 'TransactionEvent.selected(transactionId: $transactionId)';
}


}

/// @nodoc
abstract mixin class $TransactionSelectedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionSelectedCopyWith(TransactionSelected value, $Res Function(TransactionSelected) _then) = _$TransactionSelectedCopyWithImpl;
@useResult
$Res call({
 String? transactionId
});




}
/// @nodoc
class _$TransactionSelectedCopyWithImpl<$Res>
    implements $TransactionSelectedCopyWith<$Res> {
  _$TransactionSelectedCopyWithImpl(this._self, this._then);

  final TransactionSelected _self;
  final $Res Function(TransactionSelected) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? transactionId = freezed,}) {
  return _then(TransactionSelected(
freezed == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class TransactionFilterChanged implements TransactionEvent {
  const TransactionFilterChanged(this.filter);
  

 final  TransactionFilter filter;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionFilterChangedCopyWith<TransactionFilterChanged> get copyWith => _$TransactionFilterChangedCopyWithImpl<TransactionFilterChanged>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionFilterChanged&&(identical(other.filter, filter) || other.filter == filter));
}


@override
int get hashCode => Object.hash(runtimeType,filter);

@override
String toString() {
  return 'TransactionEvent.filterChanged(filter: $filter)';
}


}

/// @nodoc
abstract mixin class $TransactionFilterChangedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionFilterChangedCopyWith(TransactionFilterChanged value, $Res Function(TransactionFilterChanged) _then) = _$TransactionFilterChangedCopyWithImpl;
@useResult
$Res call({
 TransactionFilter filter
});


$TransactionFilterCopyWith<$Res> get filter;

}
/// @nodoc
class _$TransactionFilterChangedCopyWithImpl<$Res>
    implements $TransactionFilterChangedCopyWith<$Res> {
  _$TransactionFilterChangedCopyWithImpl(this._self, this._then);

  final TransactionFilterChanged _self;
  final $Res Function(TransactionFilterChanged) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? filter = null,}) {
  return _then(TransactionFilterChanged(
null == filter ? _self.filter : filter // ignore: cast_nullable_to_non_nullable
as TransactionFilter,
  ));
}

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TransactionFilterCopyWith<$Res> get filter {
  
  return $TransactionFilterCopyWith<$Res>(_self.filter, (value) {
    return _then(_self.copyWith(filter: value));
  });
}
}

/// @nodoc


class TransactionSearchQueryChanged implements TransactionEvent {
  const TransactionSearchQueryChanged(this.query);
  

 final  String query;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionSearchQueryChangedCopyWith<TransactionSearchQueryChanged> get copyWith => _$TransactionSearchQueryChangedCopyWithImpl<TransactionSearchQueryChanged>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionSearchQueryChanged&&(identical(other.query, query) || other.query == query));
}


@override
int get hashCode => Object.hash(runtimeType,query);

@override
String toString() {
  return 'TransactionEvent.searchQueryChanged(query: $query)';
}


}

/// @nodoc
abstract mixin class $TransactionSearchQueryChangedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionSearchQueryChangedCopyWith(TransactionSearchQueryChanged value, $Res Function(TransactionSearchQueryChanged) _then) = _$TransactionSearchQueryChangedCopyWithImpl;
@useResult
$Res call({
 String query
});




}
/// @nodoc
class _$TransactionSearchQueryChangedCopyWithImpl<$Res>
    implements $TransactionSearchQueryChangedCopyWith<$Res> {
  _$TransactionSearchQueryChangedCopyWithImpl(this._self, this._then);

  final TransactionSearchQueryChanged _self;
  final $Res Function(TransactionSearchQueryChanged) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? query = null,}) {
  return _then(TransactionSearchQueryChanged(
null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class TransactionTypeFilterChanged implements TransactionEvent {
  const TransactionTypeFilterChanged(this.type);
  

 final  TransactionType? type;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionTypeFilterChangedCopyWith<TransactionTypeFilterChanged> get copyWith => _$TransactionTypeFilterChangedCopyWithImpl<TransactionTypeFilterChanged>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionTypeFilterChanged&&(identical(other.type, type) || other.type == type));
}


@override
int get hashCode => Object.hash(runtimeType,type);

@override
String toString() {
  return 'TransactionEvent.typeFilterChanged(type: $type)';
}


}

/// @nodoc
abstract mixin class $TransactionTypeFilterChangedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionTypeFilterChangedCopyWith(TransactionTypeFilterChanged value, $Res Function(TransactionTypeFilterChanged) _then) = _$TransactionTypeFilterChangedCopyWithImpl;
@useResult
$Res call({
 TransactionType? type
});




}
/// @nodoc
class _$TransactionTypeFilterChangedCopyWithImpl<$Res>
    implements $TransactionTypeFilterChangedCopyWith<$Res> {
  _$TransactionTypeFilterChangedCopyWithImpl(this._self, this._then);

  final TransactionTypeFilterChanged _self;
  final $Res Function(TransactionTypeFilterChanged) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? type = freezed,}) {
  return _then(TransactionTypeFilterChanged(
freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType?,
  ));
}


}

/// @nodoc


class TransactionAccountFilterChanged implements TransactionEvent {
  const TransactionAccountFilterChanged(this.accountId);
  

 final  String? accountId;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionAccountFilterChangedCopyWith<TransactionAccountFilterChanged> get copyWith => _$TransactionAccountFilterChangedCopyWithImpl<TransactionAccountFilterChanged>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionAccountFilterChanged&&(identical(other.accountId, accountId) || other.accountId == accountId));
}


@override
int get hashCode => Object.hash(runtimeType,accountId);

@override
String toString() {
  return 'TransactionEvent.accountFilterChanged(accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class $TransactionAccountFilterChangedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionAccountFilterChangedCopyWith(TransactionAccountFilterChanged value, $Res Function(TransactionAccountFilterChanged) _then) = _$TransactionAccountFilterChangedCopyWithImpl;
@useResult
$Res call({
 String? accountId
});




}
/// @nodoc
class _$TransactionAccountFilterChangedCopyWithImpl<$Res>
    implements $TransactionAccountFilterChangedCopyWith<$Res> {
  _$TransactionAccountFilterChangedCopyWithImpl(this._self, this._then);

  final TransactionAccountFilterChanged _self;
  final $Res Function(TransactionAccountFilterChanged) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? accountId = freezed,}) {
  return _then(TransactionAccountFilterChanged(
freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class TransactionCategoryFilterChanged implements TransactionEvent {
  const TransactionCategoryFilterChanged(this.categoryId);
  

 final  String? categoryId;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionCategoryFilterChangedCopyWith<TransactionCategoryFilterChanged> get copyWith => _$TransactionCategoryFilterChangedCopyWithImpl<TransactionCategoryFilterChanged>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionCategoryFilterChanged&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId));
}


@override
int get hashCode => Object.hash(runtimeType,categoryId);

@override
String toString() {
  return 'TransactionEvent.categoryFilterChanged(categoryId: $categoryId)';
}


}

/// @nodoc
abstract mixin class $TransactionCategoryFilterChangedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionCategoryFilterChangedCopyWith(TransactionCategoryFilterChanged value, $Res Function(TransactionCategoryFilterChanged) _then) = _$TransactionCategoryFilterChangedCopyWithImpl;
@useResult
$Res call({
 String? categoryId
});




}
/// @nodoc
class _$TransactionCategoryFilterChangedCopyWithImpl<$Res>
    implements $TransactionCategoryFilterChangedCopyWith<$Res> {
  _$TransactionCategoryFilterChangedCopyWithImpl(this._self, this._then);

  final TransactionCategoryFilterChanged _self;
  final $Res Function(TransactionCategoryFilterChanged) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? categoryId = freezed,}) {
  return _then(TransactionCategoryFilterChanged(
freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class TransactionCreated implements TransactionEvent {
  const TransactionCreated({required this.title, required this.type, required this.amount, required this.accountId, this.destinationAccountId, this.categoryId, this.note, final  List<String> tags = const <String>[], this.receiptPath, this.isRecurring = false, this.recurrenceFrequency, required this.occurredAt}): _tags = tags;
  

 final  String title;
 final  TransactionType type;
 final  Money amount;
 final  String accountId;
 final  String? destinationAccountId;
 final  String? categoryId;
 final  String? note;
 final  List<String> _tags;
@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}

 final  String? receiptPath;
@JsonKey() final  bool isRecurring;
 final  RecurrenceFrequency? recurrenceFrequency;
 final  DateTime occurredAt;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionCreatedCopyWith<TransactionCreated> get copyWith => _$TransactionCreatedCopyWithImpl<TransactionCreated>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionCreated&&(identical(other.title, title) || other.title == title)&&(identical(other.type, type) || other.type == type)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.destinationAccountId, destinationAccountId) || other.destinationAccountId == destinationAccountId)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other._tags, _tags)&&(identical(other.receiptPath, receiptPath) || other.receiptPath == receiptPath)&&(identical(other.isRecurring, isRecurring) || other.isRecurring == isRecurring)&&(identical(other.recurrenceFrequency, recurrenceFrequency) || other.recurrenceFrequency == recurrenceFrequency)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt));
}


@override
int get hashCode => Object.hash(runtimeType,title,type,amount,accountId,destinationAccountId,categoryId,note,const DeepCollectionEquality().hash(_tags),receiptPath,isRecurring,recurrenceFrequency,occurredAt);

@override
String toString() {
  return 'TransactionEvent.created(title: $title, type: $type, amount: $amount, accountId: $accountId, destinationAccountId: $destinationAccountId, categoryId: $categoryId, note: $note, tags: $tags, receiptPath: $receiptPath, isRecurring: $isRecurring, recurrenceFrequency: $recurrenceFrequency, occurredAt: $occurredAt)';
}


}

/// @nodoc
abstract mixin class $TransactionCreatedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionCreatedCopyWith(TransactionCreated value, $Res Function(TransactionCreated) _then) = _$TransactionCreatedCopyWithImpl;
@useResult
$Res call({
 String title, TransactionType type, Money amount, String accountId, String? destinationAccountId, String? categoryId, String? note, List<String> tags, String? receiptPath, bool isRecurring, RecurrenceFrequency? recurrenceFrequency, DateTime occurredAt
});


$MoneyCopyWith<$Res> get amount;

}
/// @nodoc
class _$TransactionCreatedCopyWithImpl<$Res>
    implements $TransactionCreatedCopyWith<$Res> {
  _$TransactionCreatedCopyWithImpl(this._self, this._then);

  final TransactionCreated _self;
  final $Res Function(TransactionCreated) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? title = null,Object? type = null,Object? amount = null,Object? accountId = null,Object? destinationAccountId = freezed,Object? categoryId = freezed,Object? note = freezed,Object? tags = null,Object? receiptPath = freezed,Object? isRecurring = null,Object? recurrenceFrequency = freezed,Object? occurredAt = null,}) {
  return _then(TransactionCreated(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as Money,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,destinationAccountId: freezed == destinationAccountId ? _self.destinationAccountId : destinationAccountId // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,receiptPath: freezed == receiptPath ? _self.receiptPath : receiptPath // ignore: cast_nullable_to_non_nullable
as String?,isRecurring: null == isRecurring ? _self.isRecurring : isRecurring // ignore: cast_nullable_to_non_nullable
as bool,recurrenceFrequency: freezed == recurrenceFrequency ? _self.recurrenceFrequency : recurrenceFrequency // ignore: cast_nullable_to_non_nullable
as RecurrenceFrequency?,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MoneyCopyWith<$Res> get amount {
  
  return $MoneyCopyWith<$Res>(_self.amount, (value) {
    return _then(_self.copyWith(amount: value));
  });
}
}

/// @nodoc


class TransactionUpdated implements TransactionEvent {
  const TransactionUpdated(this.transaction);
  

 final  TransactionEntity transaction;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionUpdatedCopyWith<TransactionUpdated> get copyWith => _$TransactionUpdatedCopyWithImpl<TransactionUpdated>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionUpdated&&(identical(other.transaction, transaction) || other.transaction == transaction));
}


@override
int get hashCode => Object.hash(runtimeType,transaction);

@override
String toString() {
  return 'TransactionEvent.updated(transaction: $transaction)';
}


}

/// @nodoc
abstract mixin class $TransactionUpdatedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionUpdatedCopyWith(TransactionUpdated value, $Res Function(TransactionUpdated) _then) = _$TransactionUpdatedCopyWithImpl;
@useResult
$Res call({
 TransactionEntity transaction
});


$TransactionEntityCopyWith<$Res> get transaction;

}
/// @nodoc
class _$TransactionUpdatedCopyWithImpl<$Res>
    implements $TransactionUpdatedCopyWith<$Res> {
  _$TransactionUpdatedCopyWithImpl(this._self, this._then);

  final TransactionUpdated _self;
  final $Res Function(TransactionUpdated) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? transaction = null,}) {
  return _then(TransactionUpdated(
null == transaction ? _self.transaction : transaction // ignore: cast_nullable_to_non_nullable
as TransactionEntity,
  ));
}

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TransactionEntityCopyWith<$Res> get transaction {
  
  return $TransactionEntityCopyWith<$Res>(_self.transaction, (value) {
    return _then(_self.copyWith(transaction: value));
  });
}
}

/// @nodoc


class TransactionDeleted implements TransactionEvent {
  const TransactionDeleted(this.transactionId);
  

 final  String transactionId;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionDeletedCopyWith<TransactionDeleted> get copyWith => _$TransactionDeletedCopyWithImpl<TransactionDeleted>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionDeleted&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId));
}


@override
int get hashCode => Object.hash(runtimeType,transactionId);

@override
String toString() {
  return 'TransactionEvent.deleted(transactionId: $transactionId)';
}


}

/// @nodoc
abstract mixin class $TransactionDeletedCopyWith<$Res> implements $TransactionEventCopyWith<$Res> {
  factory $TransactionDeletedCopyWith(TransactionDeleted value, $Res Function(TransactionDeleted) _then) = _$TransactionDeletedCopyWithImpl;
@useResult
$Res call({
 String transactionId
});




}
/// @nodoc
class _$TransactionDeletedCopyWithImpl<$Res>
    implements $TransactionDeletedCopyWith<$Res> {
  _$TransactionDeletedCopyWithImpl(this._self, this._then);

  final TransactionDeleted _self;
  final $Res Function(TransactionDeleted) _then;

/// Create a copy of TransactionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? transactionId = null,}) {
  return _then(TransactionDeleted(
null == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
