// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AuthSession {

 int get userId; Role get role; bool get createdProfile; bool get requiresTermsAgreement; String get accessToken; SocialProvider? get socialProvider;
/// Create a copy of AuthSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthSessionCopyWith<AuthSession> get copyWith => _$AuthSessionCopyWithImpl<AuthSession>(this as AuthSession, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AuthSession;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthSession&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.createdProfile, _this.createdProfile) || other.createdProfile == _this.createdProfile)&&(identical(other.requiresTermsAgreement, _this.requiresTermsAgreement) || other.requiresTermsAgreement == _this.requiresTermsAgreement)&&(identical(other.accessToken, _this.accessToken) || other.accessToken == _this.accessToken)&&(identical(other.socialProvider, _this.socialProvider) || other.socialProvider == _this.socialProvider));
}


@override
int get hashCode {
  final _this = this as AuthSession;
  return Object.hash(runtimeType,_this.userId,_this.role,_this.createdProfile,_this.requiresTermsAgreement,_this.accessToken,_this.socialProvider);
}

@override
String toString() {
  final _this = this as AuthSession;
  return 'AuthSession(userId: ${_this.userId}, role: ${_this.role}, createdProfile: ${_this.createdProfile}, requiresTermsAgreement: ${_this.requiresTermsAgreement}, accessToken: ${_this.accessToken}, socialProvider: ${_this.socialProvider})';
}


}

/// @nodoc
abstract mixin class $AuthSessionCopyWith<$Res>  {
  factory $AuthSessionCopyWith(AuthSession value, $Res Function(AuthSession) _then) = _$AuthSessionCopyWithImpl;
@useResult
$Res call({
 int userId, Role role, bool createdProfile, bool requiresTermsAgreement, String accessToken, SocialProvider? socialProvider
});




}
/// @nodoc
class _$AuthSessionCopyWithImpl<$Res>
    implements $AuthSessionCopyWith<$Res> {
  _$AuthSessionCopyWithImpl(this._self, this._then);

  final AuthSession _self;
  final $Res Function(AuthSession) _then;

/// Create a copy of AuthSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? role = null,Object? createdProfile = null,Object? requiresTermsAgreement = null,Object? accessToken = null,Object? socialProvider = freezed,}) {
  return _then(AuthSession(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as Role,createdProfile: null == createdProfile ? _self.createdProfile : createdProfile // ignore: cast_nullable_to_non_nullable
as bool,requiresTermsAgreement: null == requiresTermsAgreement ? _self.requiresTermsAgreement : requiresTermsAgreement // ignore: cast_nullable_to_non_nullable
as bool,accessToken: null == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String,socialProvider: freezed == socialProvider ? _self.socialProvider : socialProvider // ignore: cast_nullable_to_non_nullable
as SocialProvider?,
  ));
}

}


/// Adds pattern-matching-related methods to [AuthSession].
extension AuthSessionPatterns on AuthSession {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AuthSession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AuthSession() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AuthSession value)  $default,){
final _that = this;
switch (_that) {
case _AuthSession():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AuthSession value)?  $default,){
final _that = this;
switch (_that) {
case _AuthSession() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int userId,  Role role,  bool createdProfile,  bool requiresTermsAgreement,  String accessToken,  SocialProvider? socialProvider)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AuthSession() when $default != null:
return $default(_that.userId,_that.role,_that.createdProfile,_that.requiresTermsAgreement,_that.accessToken,_that.socialProvider);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int userId,  Role role,  bool createdProfile,  bool requiresTermsAgreement,  String accessToken,  SocialProvider? socialProvider)  $default,) {final _that = this;
switch (_that) {
case _AuthSession():
return $default(_that.userId,_that.role,_that.createdProfile,_that.requiresTermsAgreement,_that.accessToken,_that.socialProvider);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int userId,  Role role,  bool createdProfile,  bool requiresTermsAgreement,  String accessToken,  SocialProvider? socialProvider)?  $default,) {final _that = this;
switch (_that) {
case _AuthSession() when $default != null:
return $default(_that.userId,_that.role,_that.createdProfile,_that.requiresTermsAgreement,_that.accessToken,_that.socialProvider);case _:
  return null;

}
}

}

/// @nodoc


class _AuthSession implements AuthSession {
  const _AuthSession({required this.userId, required this.role, required this.createdProfile, this.requiresTermsAgreement = false, required this.accessToken, this.socialProvider});
  

@override final  int userId;
@override final  Role role;
@override final  bool createdProfile;
@override@JsonKey() final  bool requiresTermsAgreement;
@override final  String accessToken;
@override final  SocialProvider? socialProvider;

/// Create a copy of AuthSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AuthSessionCopyWith<_AuthSession> get copyWith => __$AuthSessionCopyWithImpl<_AuthSession>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AuthSession&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.role, role) || other.role == role)&&(identical(other.createdProfile, createdProfile) || other.createdProfile == createdProfile)&&(identical(other.requiresTermsAgreement, requiresTermsAgreement) || other.requiresTermsAgreement == requiresTermsAgreement)&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken)&&(identical(other.socialProvider, socialProvider) || other.socialProvider == socialProvider));
}


@override
int get hashCode {
    return Object.hash(runtimeType,userId,role,createdProfile,requiresTermsAgreement,accessToken,socialProvider);
}

@override
String toString() {
    return 'AuthSession(userId: $userId, role: $role, createdProfile: $createdProfile, requiresTermsAgreement: $requiresTermsAgreement, accessToken: $accessToken, socialProvider: $socialProvider)';
}


}

/// @nodoc
abstract mixin class _$AuthSessionCopyWith<$Res> implements $AuthSessionCopyWith<$Res> {
  factory _$AuthSessionCopyWith(_AuthSession value, $Res Function(_AuthSession) _then) = __$AuthSessionCopyWithImpl;
@override @useResult
$Res call({
 int userId, Role role, bool createdProfile, bool requiresTermsAgreement, String accessToken, SocialProvider? socialProvider
});




}
/// @nodoc
class __$AuthSessionCopyWithImpl<$Res>
    implements _$AuthSessionCopyWith<$Res> {
  __$AuthSessionCopyWithImpl(this._self, this._then);

  final _AuthSession _self;
  final $Res Function(_AuthSession) _then;

/// Create a copy of AuthSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? role = null,Object? createdProfile = null,Object? requiresTermsAgreement = null,Object? accessToken = null,Object? socialProvider = freezed,}) {
  return _then(_AuthSession(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as Role,createdProfile: null == createdProfile ? _self.createdProfile : createdProfile // ignore: cast_nullable_to_non_nullable
as bool,requiresTermsAgreement: null == requiresTermsAgreement ? _self.requiresTermsAgreement : requiresTermsAgreement // ignore: cast_nullable_to_non_nullable
as bool,accessToken: null == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String,socialProvider: freezed == socialProvider ? _self.socialProvider : socialProvider // ignore: cast_nullable_to_non_nullable
as SocialProvider?,
  ));
}


}

// dart format on
