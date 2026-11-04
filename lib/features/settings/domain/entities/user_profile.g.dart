// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserProfile _$UserProfileFromJson(Map<String, dynamic> json) => _UserProfile(
  displayName: json['displayName'] as String? ?? 'Alexander Vance',
  email: json['email'] as String? ?? 'vance.a@corporate.com',
);

Map<String, dynamic> _$UserProfileToJson(_UserProfile instance) =>
    <String, dynamic>{
      'displayName': instance.displayName,
      'email': instance.email,
    };
