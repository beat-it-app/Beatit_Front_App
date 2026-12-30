// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'signup_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SignupRequest _$SignupRequestFromJson(Map<String, dynamic> json) =>
    _SignupRequest(
      identifier: json['identifier'] as String,
      password: json['password'] as String,
      email: json['email'] as String,
      termsAgreed: json['termsAgreed'] as bool,
      ageConfirmed: json['ageConfirmed'] as bool,
      termsVersion: json['termsVersion'] as String,
    );

Map<String, dynamic> _$SignupRequestToJson(_SignupRequest instance) =>
    <String, dynamic>{
      'identifier': instance.identifier,
      'password': instance.password,
      'email': instance.email,
      'termsAgreed': instance.termsAgreed,
      'ageConfirmed': instance.ageConfirmed,
      'termsVersion': instance.termsVersion,
    };
