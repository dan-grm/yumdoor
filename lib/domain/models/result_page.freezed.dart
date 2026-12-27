// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'result_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ResultPage<T> {

 List<T> get items;/// The number of results over all pages.
 int get totalCount;/// Whether there is a next page. Requesting a page past the end fails.
 bool get hasMore;/// The server couldn't be reached, so these come from the offline cache:
/// only recipes opened before, matched less precisely than the server
/// would.
 bool get fromCache;/// When the page was read from the server, if it is a page stored for
/// offline use that answers because the server can't be reached; `null`
/// for a page read just now. Unlike [fromCache], the page is as the
/// server sent it.
 DateTime? get cachedAt;/// The ids of the recipes that aren't in the results because it isn't
/// known whether they suit [RecipeQuery.diet]: not every food of theirs
/// is classified. Also those of the pages before.
 Set<int> get unclear;
/// Create a copy of ResultPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ResultPageCopyWith<T, ResultPage<T>> get copyWith => _$ResultPageCopyWithImpl<T, ResultPage<T>>(this as ResultPage<T>, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ResultPage<T>;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ResultPage<T>&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.totalCount, _this.totalCount) || other.totalCount == _this.totalCount)&&(identical(other.hasMore, _this.hasMore) || other.hasMore == _this.hasMore)&&(identical(other.fromCache, _this.fromCache) || other.fromCache == _this.fromCache)&&(identical(other.cachedAt, _this.cachedAt) || other.cachedAt == _this.cachedAt)&&const DeepCollectionEquality().equals(other.unclear, _this.unclear));
}


@override
int get hashCode {
  final _this = this as ResultPage<T>;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.totalCount,_this.hasMore,_this.fromCache,_this.cachedAt,const DeepCollectionEquality().hash(_this.unclear));
}

@override
String toString() {
  final _this = this as ResultPage<T>;
  return 'ResultPage<$T>(items: ${_this.items}, totalCount: ${_this.totalCount}, hasMore: ${_this.hasMore}, fromCache: ${_this.fromCache}, cachedAt: ${_this.cachedAt}, unclear: ${_this.unclear})';
}


}

/// @nodoc
abstract mixin class $ResultPageCopyWith<T,$Res>  {
  factory $ResultPageCopyWith(ResultPage<T> value, $Res Function(ResultPage<T>) _then) = _$ResultPageCopyWithImpl;
@useResult
$Res call({
 List<T> items, int totalCount, bool hasMore, bool fromCache, DateTime? cachedAt, Set<int> unclear
});




}
/// @nodoc
class _$ResultPageCopyWithImpl<T,$Res>
    implements $ResultPageCopyWith<T, $Res> {
  _$ResultPageCopyWithImpl(this._self, this._then);

  final ResultPage<T> _self;
  final $Res Function(ResultPage<T>) _then;

/// Create a copy of ResultPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? totalCount = null,Object? hasMore = null,Object? fromCache = null,Object? cachedAt = freezed,Object? unclear = null,}) {
  return _then(ResultPage(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<T>,totalCount: null == totalCount ? _self.totalCount : totalCount // ignore: cast_nullable_to_non_nullable
as int,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,fromCache: null == fromCache ? _self.fromCache : fromCache // ignore: cast_nullable_to_non_nullable
as bool,cachedAt: freezed == cachedAt ? _self.cachedAt : cachedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,unclear: null == unclear ? _self.unclear : unclear // ignore: cast_nullable_to_non_nullable
as Set<int>,
  ));
}

}


/// Adds pattern-matching-related methods to [ResultPage].
extension ResultPagePatterns<T> on ResultPage<T> {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ResultPage<T> value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ResultPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ResultPage<T> value)  $default,){
final _that = this;
switch (_that) {
case _ResultPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ResultPage<T> value)?  $default,){
final _that = this;
switch (_that) {
case _ResultPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<T> items,  int totalCount,  bool hasMore,  bool fromCache,  DateTime? cachedAt,  Set<int> unclear)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ResultPage() when $default != null:
return $default(_that.items,_that.totalCount,_that.hasMore,_that.fromCache,_that.cachedAt,_that.unclear);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<T> items,  int totalCount,  bool hasMore,  bool fromCache,  DateTime? cachedAt,  Set<int> unclear)  $default,) {final _that = this;
switch (_that) {
case _ResultPage():
return $default(_that.items,_that.totalCount,_that.hasMore,_that.fromCache,_that.cachedAt,_that.unclear);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<T> items,  int totalCount,  bool hasMore,  bool fromCache,  DateTime? cachedAt,  Set<int> unclear)?  $default,) {final _that = this;
switch (_that) {
case _ResultPage() when $default != null:
return $default(_that.items,_that.totalCount,_that.hasMore,_that.fromCache,_that.cachedAt,_that.unclear);case _:
  return null;

}
}

}

/// @nodoc


class _ResultPage<T> implements ResultPage<T> {
  const _ResultPage({required  List<T> items, required this.totalCount, required this.hasMore, this.fromCache = false, this.cachedAt,  Set<int> unclear = const {}}): _items = items,_unclear = unclear;
  

 final  List<T> _items;
@override List<T> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// The number of results over all pages.
@override final  int totalCount;
/// Whether there is a next page. Requesting a page past the end fails.
@override final  bool hasMore;
/// The server couldn't be reached, so these come from the offline cache:
/// only recipes opened before, matched less precisely than the server
/// would.
@override@JsonKey() final  bool fromCache;
/// When the page was read from the server, if it is a page stored for
/// offline use that answers because the server can't be reached; `null`
/// for a page read just now. Unlike [fromCache], the page is as the
/// server sent it.
@override final  DateTime? cachedAt;
/// The ids of the recipes that aren't in the results because it isn't
/// known whether they suit [RecipeQuery.diet]: not every food of theirs
/// is classified. Also those of the pages before.
 final  Set<int> _unclear;
/// The ids of the recipes that aren't in the results because it isn't
/// known whether they suit [RecipeQuery.diet]: not every food of theirs
/// is classified. Also those of the pages before.
@override@JsonKey() Set<int> get unclear {
  if (_unclear is EqualUnmodifiableSetView) return _unclear;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_unclear);
}


/// Create a copy of ResultPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ResultPageCopyWith<T, _ResultPage<T>> get copyWith => __$ResultPageCopyWithImpl<T, _ResultPage<T>>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ResultPage<T>&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.totalCount, totalCount) || other.totalCount == totalCount)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore)&&(identical(other.fromCache, fromCache) || other.fromCache == fromCache)&&(identical(other.cachedAt, cachedAt) || other.cachedAt == cachedAt)&&const DeepCollectionEquality().equals(other.unclear, _unclear));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),totalCount,hasMore,fromCache,cachedAt,const DeepCollectionEquality().hash(_unclear));
}

@override
String toString() {
    return 'ResultPage<$T>(items: $items, totalCount: $totalCount, hasMore: $hasMore, fromCache: $fromCache, cachedAt: $cachedAt, unclear: $unclear)';
}


}

/// @nodoc
abstract mixin class _$ResultPageCopyWith<T,$Res> implements $ResultPageCopyWith<T, $Res> {
  factory _$ResultPageCopyWith(_ResultPage<T> value, $Res Function(_ResultPage<T>) _then) = __$ResultPageCopyWithImpl;
@override @useResult
$Res call({
 List<T> items, int totalCount, bool hasMore, bool fromCache, DateTime? cachedAt, Set<int> unclear
});




}
/// @nodoc
class __$ResultPageCopyWithImpl<T,$Res>
    implements _$ResultPageCopyWith<T, $Res> {
  __$ResultPageCopyWithImpl(this._self, this._then);

  final _ResultPage<T> _self;
  final $Res Function(_ResultPage<T>) _then;

/// Create a copy of ResultPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? totalCount = null,Object? hasMore = null,Object? fromCache = null,Object? cachedAt = freezed,Object? unclear = null,}) {
  return _then(_ResultPage<T>(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<T>,totalCount: null == totalCount ? _self.totalCount : totalCount // ignore: cast_nullable_to_non_nullable
as int,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,fromCache: null == fromCache ? _self.fromCache : fromCache // ignore: cast_nullable_to_non_nullable
as bool,cachedAt: freezed == cachedAt ? _self.cachedAt : cachedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,unclear: null == unclear ? _self._unclear : unclear // ignore: cast_nullable_to_non_nullable
as Set<int>,
  ));
}


}

// dart format on
