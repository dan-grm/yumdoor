// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recipe_book.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RecipeBook {

 int get id; String get name; String get description;/// Who created it. Only they can edit or delete it, or remove recipes
/// from it; the users it is shared with can see it and add recipes.
 UserRef get owner;/// Whether the current user is the [owner].
 bool get own;/// The users the owner shared it with.
 List<UserRef> get sharedWith;/// The saved search that makes it dynamic, `null` for a plain book.
 SavedFilter? get savedSearch;/// Its position among the owner's books, set on Tandoor. The same for
/// everyone it is shared with.
 int get order;
/// Create a copy of RecipeBook
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecipeBookCopyWith<RecipeBook> get copyWith => _$RecipeBookCopyWithImpl<RecipeBook>(this as RecipeBook, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecipeBook;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecipeBook&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.owner, _this.owner) || other.owner == _this.owner)&&(identical(other.own, _this.own) || other.own == _this.own)&&const DeepCollectionEquality().equals(other.sharedWith, _this.sharedWith)&&(identical(other.savedSearch, _this.savedSearch) || other.savedSearch == _this.savedSearch)&&(identical(other.order, _this.order) || other.order == _this.order));
}


@override
int get hashCode {
  final _this = this as RecipeBook;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.owner,_this.own,const DeepCollectionEquality().hash(_this.sharedWith),_this.savedSearch,_this.order);
}

@override
String toString() {
  final _this = this as RecipeBook;
  return 'RecipeBook(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, owner: ${_this.owner}, own: ${_this.own}, sharedWith: ${_this.sharedWith}, savedSearch: ${_this.savedSearch}, order: ${_this.order})';
}


}

/// @nodoc
abstract mixin class $RecipeBookCopyWith<$Res>  {
  factory $RecipeBookCopyWith(RecipeBook value, $Res Function(RecipeBook) _then) = _$RecipeBookCopyWithImpl;
@useResult
$Res call({
 int id, String name, String description, UserRef owner, bool own, List<UserRef> sharedWith, SavedFilter? savedSearch, int order
});


$UserRefCopyWith<$Res> get owner;$SavedFilterCopyWith<$Res>? get savedSearch;

}
/// @nodoc
class _$RecipeBookCopyWithImpl<$Res>
    implements $RecipeBookCopyWith<$Res> {
  _$RecipeBookCopyWithImpl(this._self, this._then);

  final RecipeBook _self;
  final $Res Function(RecipeBook) _then;

/// Create a copy of RecipeBook
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = null,Object? owner = null,Object? own = null,Object? sharedWith = null,Object? savedSearch = freezed,Object? order = null,}) {
  return _then(RecipeBook(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,owner: null == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as UserRef,own: null == own ? _self.own : own // ignore: cast_nullable_to_non_nullable
as bool,sharedWith: null == sharedWith ? _self.sharedWith : sharedWith // ignore: cast_nullable_to_non_nullable
as List<UserRef>,savedSearch: freezed == savedSearch ? _self.savedSearch : savedSearch // ignore: cast_nullable_to_non_nullable
as SavedFilter?,order: null == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of RecipeBook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserRefCopyWith<$Res> get owner {
  
  return $UserRefCopyWith<$Res>(_self.owner, (value) {
    return _then(_self.copyWith(owner: value));
  });
}/// Create a copy of RecipeBook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SavedFilterCopyWith<$Res>? get savedSearch {
    if (_self.savedSearch == null) {
    return null;
  }

  return $SavedFilterCopyWith<$Res>(_self.savedSearch!, (value) {
    return _then(_self.copyWith(savedSearch: value));
  });
}
}


/// Adds pattern-matching-related methods to [RecipeBook].
extension RecipeBookPatterns on RecipeBook {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecipeBook value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecipeBook() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecipeBook value)  $default,){
final _that = this;
switch (_that) {
case _RecipeBook():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecipeBook value)?  $default,){
final _that = this;
switch (_that) {
case _RecipeBook() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String name,  String description,  UserRef owner,  bool own,  List<UserRef> sharedWith,  SavedFilter? savedSearch,  int order)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecipeBook() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.owner,_that.own,_that.sharedWith,_that.savedSearch,_that.order);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String name,  String description,  UserRef owner,  bool own,  List<UserRef> sharedWith,  SavedFilter? savedSearch,  int order)  $default,) {final _that = this;
switch (_that) {
case _RecipeBook():
return $default(_that.id,_that.name,_that.description,_that.owner,_that.own,_that.sharedWith,_that.savedSearch,_that.order);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String name,  String description,  UserRef owner,  bool own,  List<UserRef> sharedWith,  SavedFilter? savedSearch,  int order)?  $default,) {final _that = this;
switch (_that) {
case _RecipeBook() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.owner,_that.own,_that.sharedWith,_that.savedSearch,_that.order);case _:
  return null;

}
}

}

/// @nodoc


class _RecipeBook extends RecipeBook {
  const _RecipeBook({required this.id, required this.name, this.description = '', required this.owner, required this.own,  List<UserRef> sharedWith = const [], this.savedSearch, this.order = 0}): _sharedWith = sharedWith,super._();
  

@override final  int id;
@override final  String name;
@override@JsonKey() final  String description;
/// Who created it. Only they can edit or delete it, or remove recipes
/// from it; the users it is shared with can see it and add recipes.
@override final  UserRef owner;
/// Whether the current user is the [owner].
@override final  bool own;
/// The users the owner shared it with.
 final  List<UserRef> _sharedWith;
/// The users the owner shared it with.
@override@JsonKey() List<UserRef> get sharedWith {
  if (_sharedWith is EqualUnmodifiableListView) return _sharedWith;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sharedWith);
}

/// The saved search that makes it dynamic, `null` for a plain book.
@override final  SavedFilter? savedSearch;
/// Its position among the owner's books, set on Tandoor. The same for
/// everyone it is shared with.
@override@JsonKey() final  int order;

/// Create a copy of RecipeBook
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecipeBookCopyWith<_RecipeBook> get copyWith => __$RecipeBookCopyWithImpl<_RecipeBook>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecipeBook&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.owner, owner) || other.owner == owner)&&(identical(other.own, own) || other.own == own)&&const DeepCollectionEquality().equals(other.sharedWith, _sharedWith)&&(identical(other.savedSearch, savedSearch) || other.savedSearch == savedSearch)&&(identical(other.order, order) || other.order == order));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,description,owner,own,const DeepCollectionEquality().hash(_sharedWith),savedSearch,order);
}

@override
String toString() {
    return 'RecipeBook(id: $id, name: $name, description: $description, owner: $owner, own: $own, sharedWith: $sharedWith, savedSearch: $savedSearch, order: $order)';
}


}

/// @nodoc
abstract mixin class _$RecipeBookCopyWith<$Res> implements $RecipeBookCopyWith<$Res> {
  factory _$RecipeBookCopyWith(_RecipeBook value, $Res Function(_RecipeBook) _then) = __$RecipeBookCopyWithImpl;
@override @useResult
$Res call({
 int id, String name, String description, UserRef owner, bool own, List<UserRef> sharedWith, SavedFilter? savedSearch, int order
});


@override $UserRefCopyWith<$Res> get owner;@override $SavedFilterCopyWith<$Res>? get savedSearch;

}
/// @nodoc
class __$RecipeBookCopyWithImpl<$Res>
    implements _$RecipeBookCopyWith<$Res> {
  __$RecipeBookCopyWithImpl(this._self, this._then);

  final _RecipeBook _self;
  final $Res Function(_RecipeBook) _then;

/// Create a copy of RecipeBook
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = null,Object? owner = null,Object? own = null,Object? sharedWith = null,Object? savedSearch = freezed,Object? order = null,}) {
  return _then(_RecipeBook(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,owner: null == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as UserRef,own: null == own ? _self.own : own // ignore: cast_nullable_to_non_nullable
as bool,sharedWith: null == sharedWith ? _self._sharedWith : sharedWith // ignore: cast_nullable_to_non_nullable
as List<UserRef>,savedSearch: freezed == savedSearch ? _self.savedSearch : savedSearch // ignore: cast_nullable_to_non_nullable
as SavedFilter?,order: null == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of RecipeBook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserRefCopyWith<$Res> get owner {
  
  return $UserRefCopyWith<$Res>(_self.owner, (value) {
    return _then(_self.copyWith(owner: value));
  });
}/// Create a copy of RecipeBook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SavedFilterCopyWith<$Res>? get savedSearch {
    if (_self.savedSearch == null) {
    return null;
  }

  return $SavedFilterCopyWith<$Res>(_self.savedSearch!, (value) {
    return _then(_self.copyWith(savedSearch: value));
  });
}
}

/// @nodoc
mixin _$RecipeBookList {

 List<RecipeBook> get books;/// When the books were read from the server, if they come from the
/// offline cache because it can't be reached; `null` for books read just
/// now.
 DateTime? get cachedAt;
/// Create a copy of RecipeBookList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecipeBookListCopyWith<RecipeBookList> get copyWith => _$RecipeBookListCopyWithImpl<RecipeBookList>(this as RecipeBookList, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecipeBookList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecipeBookList&&const DeepCollectionEquality().equals(other.books, _this.books)&&(identical(other.cachedAt, _this.cachedAt) || other.cachedAt == _this.cachedAt));
}


@override
int get hashCode {
  final _this = this as RecipeBookList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.books),_this.cachedAt);
}

@override
String toString() {
  final _this = this as RecipeBookList;
  return 'RecipeBookList(books: ${_this.books}, cachedAt: ${_this.cachedAt})';
}


}

/// @nodoc
abstract mixin class $RecipeBookListCopyWith<$Res>  {
  factory $RecipeBookListCopyWith(RecipeBookList value, $Res Function(RecipeBookList) _then) = _$RecipeBookListCopyWithImpl;
@useResult
$Res call({
 List<RecipeBook> books, DateTime? cachedAt
});




}
/// @nodoc
class _$RecipeBookListCopyWithImpl<$Res>
    implements $RecipeBookListCopyWith<$Res> {
  _$RecipeBookListCopyWithImpl(this._self, this._then);

  final RecipeBookList _self;
  final $Res Function(RecipeBookList) _then;

/// Create a copy of RecipeBookList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? books = null,Object? cachedAt = freezed,}) {
  return _then(RecipeBookList(
books: null == books ? _self.books : books // ignore: cast_nullable_to_non_nullable
as List<RecipeBook>,cachedAt: freezed == cachedAt ? _self.cachedAt : cachedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [RecipeBookList].
extension RecipeBookListPatterns on RecipeBookList {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecipeBookList value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecipeBookList() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecipeBookList value)  $default,){
final _that = this;
switch (_that) {
case _RecipeBookList():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecipeBookList value)?  $default,){
final _that = this;
switch (_that) {
case _RecipeBookList() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<RecipeBook> books,  DateTime? cachedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecipeBookList() when $default != null:
return $default(_that.books,_that.cachedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<RecipeBook> books,  DateTime? cachedAt)  $default,) {final _that = this;
switch (_that) {
case _RecipeBookList():
return $default(_that.books,_that.cachedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<RecipeBook> books,  DateTime? cachedAt)?  $default,) {final _that = this;
switch (_that) {
case _RecipeBookList() when $default != null:
return $default(_that.books,_that.cachedAt);case _:
  return null;

}
}

}

/// @nodoc


class _RecipeBookList implements RecipeBookList {
  const _RecipeBookList({required  List<RecipeBook> books, this.cachedAt}): _books = books;
  

 final  List<RecipeBook> _books;
@override List<RecipeBook> get books {
  if (_books is EqualUnmodifiableListView) return _books;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_books);
}

/// When the books were read from the server, if they come from the
/// offline cache because it can't be reached; `null` for books read just
/// now.
@override final  DateTime? cachedAt;

/// Create a copy of RecipeBookList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecipeBookListCopyWith<_RecipeBookList> get copyWith => __$RecipeBookListCopyWithImpl<_RecipeBookList>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecipeBookList&&const DeepCollectionEquality().equals(other.books, _books)&&(identical(other.cachedAt, cachedAt) || other.cachedAt == cachedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_books),cachedAt);
}

@override
String toString() {
    return 'RecipeBookList(books: $books, cachedAt: $cachedAt)';
}


}

/// @nodoc
abstract mixin class _$RecipeBookListCopyWith<$Res> implements $RecipeBookListCopyWith<$Res> {
  factory _$RecipeBookListCopyWith(_RecipeBookList value, $Res Function(_RecipeBookList) _then) = __$RecipeBookListCopyWithImpl;
@override @useResult
$Res call({
 List<RecipeBook> books, DateTime? cachedAt
});




}
/// @nodoc
class __$RecipeBookListCopyWithImpl<$Res>
    implements _$RecipeBookListCopyWith<$Res> {
  __$RecipeBookListCopyWithImpl(this._self, this._then);

  final _RecipeBookList _self;
  final $Res Function(_RecipeBookList) _then;

/// Create a copy of RecipeBookList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? books = null,Object? cachedAt = freezed,}) {
  return _then(_RecipeBookList(
books: null == books ? _self._books : books // ignore: cast_nullable_to_non_nullable
as List<RecipeBook>,cachedAt: freezed == cachedAt ? _self.cachedAt : cachedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
