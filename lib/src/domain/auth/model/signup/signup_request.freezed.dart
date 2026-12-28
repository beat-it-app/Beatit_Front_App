// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'signup_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SignupRequest {

 String get identifier; String get password; String get email; bool get termsAgreed; bool get ageConfirmed; String get termsVersion;
/// Create a copy of SignupRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SignupRequestCopyWith<SignupRequest> get copyWith => _$SignupRequestCopyWithImpl<SignupRequest>(this as SignupRequest, _$identity);

  /// Serializes this SignupRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SignupRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SignupRequest&&(identical(other.identifier, _this.identifier) || other.identifier == _this.identifier)&&(identical(other.password, _this.password) || other.password == _this.password)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.termsAgreed, _this.termsAgreed) || other.termsAgreed == _this.termsAgreed)&&(identical(other.ageConfirmed, _this.ageConfirmed) || other.ageConfirmed == _this.ageConfirmed)&&(identical(other.termsVersion, _this.termsVersion) || other.termsVersion == _this.termsVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SignupRequest;
  return Object.hash(runtimeType,_this.identifier,_this.password,_this.email,_this.termsAgreed,_this.ageConfirmed,_this.termsVersion);
}

@override
String toString() {
  final _this = this as SignupRequest;
  return 'SignupRequest(identifier: ${_this.identifier}, password: ${_this.password}, email: ${_this.email}, termsAgreed: ${_this.termsAgreed}, ageConfirmed: ${_this.ageConfirmed}, termsVersion: ${_this.termsVersion})';
}


}

/// @nodoc
abstract mixin class $SignupRequestCopyWith<$Res>  {
  factory $SignupRequestCopyWith(SignupRequest value, $Res Function(SignupRequest) _then) = _$SignupRequestCopyWithImpl;
@useResult
$Res call({
 String identifier, String password, String email, bool termsAgreed, bool ageConfirmed, String termsVersion
});




}
/// @nodoc
class _$SignupRequestCopyWithImpl<$Res>
    implements $SignupRequestCopyWith<$Res> {
  _$SignupRequestCopyWithImpl(this._self, this._then);

  final SignupRequest _self;
  final $Res Function(SignupRequest) _then;

/// Create a copy of SignupRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? identifier = null,Object? password = null,Object? email = null,Object? termsAgreed = null,Object? ageConfirmed = null,Object? termsVersion = null,}) {
  return _then(SignupRequest(
identifier: null == identifier ? _self.identifier : identifier // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,termsAgreed: null == termsAgreed ? _self.termsAgreed : termsAgreed // ignore: cast_nullable_to_non_nullable
as bool,ageConfirmed: null == ageConfirmed ? _self.ageConfirmed : ageConfirmed // ignore: cast_nullable_to_non_nullable
as bool,termsVersion: null == termsVersion ? _self.termsVersion : termsVersion // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SignupRequest].
extension SignupRequestPatterns on SignupRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SignupRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SignupRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SignupRequest value)  $default,){
final _that = this;
switch (_that) {
case _SignupRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SignupRequest value)?  $default,){
final _that = this;
switch (_that) {
case _SignupRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String identifier,  String password,  String email,  bool termsAgreed,  bool ageConfirmed,  String termsVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SignupRequest() when $default != null:
return $default(_that.identifier,_that.password,_that.email,_that.termsAgreed,_that.ageConfirmed,_that.termsVersion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String identifier,  String password,  String email,  bool termsAgreed,  bool ageConfirmed,  String termsVersion)  $default,) {final _that = this;
switch (_that) {
case _SignupRequest():
return $default(_that.identifier,_that.password,_that.email,_that.termsAgreed,_that.ageConfirmed,_that.termsVersion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String identifier,  String password,  String email,  bool termsAgreed,  bool ageConfirmed,  String termsVersion)?  $default,) {final _that = this;
switch (_that) {
case _SignupRequest() when $default != null:
return $default(_that.identifier,_that.password,_that.email,_that.termsAgreed,_that.ageConfirmed,_that.termsVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SignupRequest implements SignupRequest {
  const _SignupRequest({required this.identifier, required this.password, required this.email, required this.termsAgreed, required this.ageConfirmed, required this.termsVersion});
  factory _SignupRequest.fromJson(Map<String, dynamic> json) => _$SignupRequestFromJson(json);

@override final  String identifier;
@override final  String password;
@override final  String email;
@override final  bool termsAgreed;
@override final  bool ageConfirmed;
@override final  String termsVersion;

/// Create a copy of SignupRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SignupRequestCopyWith<_SignupRequest> get copyWith => __$SignupRequestCopyWithImpl<_SignupRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SignupRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SignupRequest&&(identical(other.identifier, identifier) || other.identifier == identifier)&&(identical(other.password, password) || other.password == password)&&(identical(other.email, email) || other.email == email)&&(identical(other.termsAgreed, termsAgreed) || other.termsAgreed == termsAgreed)&&(identical(other.ageConfirmed, ageConfirmed) || other.ageConfirmed == ageConfirmed)&&(identical(other.termsVersion, termsVersion) || other.termsVersion == termsVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,identifier,password,email,termsAgreed,ageConfirmed,termsVersion);
}

@override
String toString() {
    return 'SignupRequest(identifier: $identifier, password: $password, email: $email, termsAgreed: $termsAgreed, ageConfirmed: $ageConfirmed, termsVersion: $termsVersion)';
}


}

/// @nodoc
abstract mixin class _$SignupRequestCopyWith<$Res> implements $SignupRequestCopyWith<$Res> {
  factory _$SignupRequestCopyWith(_SignupRequest value, $Res Function(_SignupRequest) _then) = __$SignupRequestCopyWithImpl;
@override @useResult
$Res call({
 String identifier, String password, String email, bool termsAgreed, bool ageConfirmed, String termsVersion
});




}
/// @nodoc
class __$SignupRequestCopyWithImpl<$Res>
    implements _$SignupRequestCopyWith<$Res> {
  __$SignupRequestCopyWithImpl(this._self, this._then);

  final _SignupRequest _self;
  final $Res Function(_SignupRequest) _then;

/// Create a copy of SignupRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? identifier = null,Object? password = null,Object? email = null,Object? termsAgreed = null,Object? ageConfirmed = null,Object? termsVersion = null,}) {
  return _then(_SignupRequest(
identifier: null == identifier ? _self.identifier : identifier // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,termsAgreed: null == termsAgreed ? _self.termsAgreed : termsAgreed // ignore: cast_nullable_to_non_nullable
as bool,ageConfirmed: null == ageConfirmed ? _self.ageConfirmed : ageConfirmed // ignore: cast_nullable_to_non_nullable
as bool,termsVersion: null == termsVersion ? _self.termsVersion : termsVersion // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
