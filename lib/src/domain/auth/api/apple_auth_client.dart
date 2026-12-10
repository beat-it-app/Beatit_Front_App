import 'package:flutter/foundation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AppleAuthCredentialResult {
  final String identityToken;
  final String? email;
  final String? fullName;

  const AppleAuthCredentialResult({
    required this.identityToken,
    this.email,
    this.fullName,
  });
}

class AppleAuthClient {
  String? _buildFullName(AuthorizationCredentialAppleID credential) {
    final parts = <String>[
      if (credential.familyName != null &&
          credential.familyName!.trim().isNotEmpty)
        credential.familyName!.trim(),
      if (credential.givenName != null &&
          credential.givenName!.trim().isNotEmpty)
        credential.givenName!.trim(),
    ];
    if (parts.isEmpty) return null;
    // 한국어/영문 표기 상황에 맞게 조합 (예: "김지원" 또는 "Jiwon Kim")
    return parts.join(' ');
  }

  Future<AppleAuthCredentialResult?> getCredential() async {
    debugPrint('[AppleAuth] SDK login started');

    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final identityToken = credential.identityToken;
      if (identityToken == null || identityToken.trim().isEmpty) {
        throw StateError('Apple ID Token을 가져오지 못했습니다.');
      }

      final fullName = _buildFullName(credential);
      debugPrint(
        '[AppleAuth] identityToken acquired, email: ${credential.email}, fullName: $fullName',
      );

      return AppleAuthCredentialResult(
        identityToken: identityToken,
        email: credential.email,
        fullName: fullName,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        debugPrint('[AppleAuth] SDK login cancelled');
        return null;
      }
      debugPrint('[AppleAuth] SDK login error: $e');
      rethrow;
    }
  }
}
