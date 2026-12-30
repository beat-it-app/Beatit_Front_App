import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beatit_front_app/src/core/network/auth_token_storage.dart';
import 'package:beatit_front_app/src/domain/auth/api/apple_auth_client.dart';
import 'package:beatit_front_app/src/domain/auth/api/auth_api.dart';
import 'package:beatit_front_app/src/domain/auth/api/auth_push_registration.dart';
import 'package:beatit_front_app/src/domain/auth/api/google_auth_client.dart';
import 'package:beatit_front_app/src/domain/auth/api/kakao_auth_client.dart';
import 'package:beatit_front_app/src/domain/auth/api/naver_auth_client.dart';
import 'package:beatit_front_app/src/domain/auth/model/login/auth_login_result.dart';
import 'package:beatit_front_app/src/domain/auth/model/login/auth_session.dart';
import 'package:beatit_front_app/src/domain/auth/model/login/google_login_request.dart';
import 'package:beatit_front_app/src/domain/auth/model/login/login_request.dart';
import 'package:beatit_front_app/src/domain/auth/model/login/login_response.dart';
import 'package:beatit_front_app/src/domain/auth/model/terms_version.dart';
import 'package:beatit_front_app/src/domain/auth/provider/auth_api_provider.dart';

import 'mypage_provider.dart';

final authPushRegistrationProvider = Provider<AuthPushRegistration>((ref) {
  final registration = AuthPushRegistration();
  ref.onDispose(registration.dispose);
  return registration;
});

final googleAuthClientProvider = Provider<GoogleAuthClient>((ref) {
  return GoogleAuthClient();
});

final naverAuthClientProvider = Provider<NaverAuthClient>((ref) {
  return NaverAuthClient();
});

final kakaoAuthClientProvider = Provider<KakaoAuthClient>((ref) {
  return KakaoAuthClient();
});

final appleAuthClientProvider = Provider<AppleAuthClient>((ref) {
  return AppleAuthClient();
});

final authProvider = NotifierProvider<AuthNotifier, AsyncValue<AuthSession?>>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AsyncValue<AuthSession?>> {
  @override
  AsyncValue<AuthSession?> build() {
    return const AsyncData(null);
  }

  String? _appleFullName;

  /// 프로필 생성 화면 진입 시 애플 로그인 이름을 1회성으로 꺼내고 비웁니다.
  String? takeAppleFullName() {
    final name = _appleFullName;
    _appleFullName = null;
    return name;
  }

  static const Set<String> _invalidRefreshTokenCodes = {
    'LOGIN-006',
    'LOGIN-007',
    'LOGIN-008',
  };

  Future<AuthSession?> restoreSession() async {
    final tokenStorage = ref.read(authTokenStorageProvider);

    try {
      final refreshToken = await tokenStorage.readRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        await tokenStorage.deleteTokens();
        state = const AsyncData(null);
        return null;
      }

      state = const AsyncLoading();

      final result = await ref
          .read(authApiProvider)
          .reissueLogin(refreshToken: refreshToken);

      await tokenStorage.saveTokens(
        accessToken: result.session.accessToken,
        refreshToken: result.refreshToken,
      );

      state = AsyncData(result.session);
      _startTokenRefreshListener();
      unawaited(_registerPushAfterRestore(result.session.accessToken));
      return result.session;
    } on AuthApiException catch (error, stackTrace) {
      debugPrint(
        '[Auth] session restore failed: ${error.code} ${error.message}',
      );

      if (_invalidRefreshTokenCodes.contains(error.code)) {
        await tokenStorage.deleteTokens();
        state = const AsyncData(null);
      } else {
        state = AsyncError(error, stackTrace);
      }
      return null;
    } catch (error, stackTrace) {
      debugPrint('[Auth] session restore failed: $error');
      state = AsyncError(error, stackTrace);
      return null;
    }
  }

  static const String withdrawnAccountCode = 'LOGIN-011';

  Future<void> Function()? _pendingRestore;

  Future<void> restoreAccount() async {
    final retry = _pendingRestore;
    _pendingRestore = null;
    await retry?.call();
  }

  void cancelRestore() {
    _pendingRestore = null;
  }

  Future<AuthLoginResult> _authenticateOrKeepRestore(
    Future<AuthLoginResult> Function() authenticate, {
    required bool isRestore,
    required Future<void> Function() retryWithRestore,
  }) async {
    try {
      return await authenticate();
    } on AuthApiException catch (error) {
      if (!isRestore && error.code == withdrawnAccountCode) {
        _pendingRestore = retryWithRestore;
      }
      rethrow;
    }
  }

  Future<void> login({
    required String identifier,
    required String password,
    required bool rememberMe,
    bool isRestore = false,
  }) async {
    if (state.isLoading) return;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final authApi = ref.read(authApiProvider);
      final tokenStorage = ref.read(authTokenStorageProvider);

      final deviceFields = await ref
          .read(authPushRegistrationProvider)
          .collectLoginFields();
      final result = await _authenticateOrKeepRestore(
        () => authApi.login(
          LoginRequest(
            identifier: identifier,
            password: password,
            rememberMe: rememberMe,
            isRestore: isRestore,
          ),
          deviceFields: deviceFields,
        ),
        isRestore: isRestore,
        retryWithRestore: () => login(
          identifier: identifier,
          password: password,
          rememberMe: rememberMe,
          isRestore: true,
        ),
      );

      await tokenStorage.saveTokens(
        accessToken: result.session.accessToken,
        refreshToken: result.refreshToken,
      );

      _startTokenRefreshListener();
      if (deviceFields['pushToken'] == null) {
        unawaited(_retryPushRegistration(result.session.accessToken));
      }
      return result.session;
    });
  }

  Future<void> loginWithGoogle() => _loginWithSocial(
    getToken: () => ref.read(googleAuthClientProvider).getIdToken(),
    authenticate: (token, deviceFields, isRestore) => ref
        .read(authApiProvider)
        .loginWithGoogle(
          GoogleLoginRequest(idToken: token, isRestore: isRestore),
          deviceFields: deviceFields,
        ),
  );

  Future<void> loginWithNaver({BuildContext? context}) => _loginWithSocial(
    getToken: () =>
        ref.read(naverAuthClientProvider).getAccessToken(context: context),
    authenticate: (token, deviceFields, isRestore) => ref
        .read(authApiProvider)
        .loginWithNaver(
          accessToken: token,
          isRestore: isRestore,
          deviceFields: deviceFields,
        ),
  );

  Future<void> loginWithKakao() => _loginWithSocial(
    getToken: () => ref.read(kakaoAuthClientProvider).getAccessToken(),
    authenticate: (token, deviceFields, isRestore) => ref
        .read(authApiProvider)
        .loginWithKakao(
          accessToken: token,
          isRestore: isRestore,
          deviceFields: deviceFields,
        ),
  );

  Future<void> loginWithApple({bool isRestore = false}) async {
    if (state.isLoading) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      debugPrint('[Auth] Apple SDK login started');
      final credential = await ref
          .read(appleAuthClientProvider)
          .getCredential();
      if (credential == null) {
        debugPrint('[Auth] Apple SDK login cancelled');
        return null;
      }

      _appleFullName = credential.fullName;

      debugPrint(
        '[Auth] Apple SDK credential acquired, fullName: ${credential.fullName}',
      );
      final deviceFields = await ref
          .read(authPushRegistrationProvider)
          .collectLoginFields(includePushToken: false);

      debugPrint('[Auth] BeatIt Apple server login started');
      final result = await _authenticateOrKeepRestore(
        () => ref
            .read(authApiProvider)
            .loginWithApple(
              identityToken: credential.identityToken,
              email: credential.email,
              isRestore: isRestore,
              deviceFields: deviceFields,
            ),
        isRestore: isRestore,
        retryWithRestore: () => loginWithApple(isRestore: true),
      );

      await ref
          .read(authTokenStorageProvider)
          .saveTokens(
            accessToken: result.session.accessToken,
            refreshToken: result.refreshToken,
          );
      debugPrint('[Auth] BeatIt Apple session saved');

      _startTokenRefreshListener();
      unawaited(_retryPushRegistration(result.session.accessToken));
      return result.session;
    });
  }

  Future<void> _loginWithSocial({
    required Future<String?> Function() getToken,
    required Future<AuthLoginResult> Function(
      String token,
      Map<String, dynamic> deviceFields,
      bool isRestore,
    )
    authenticate,
    bool isRestore = false,
  }) async {
    if (state.isLoading) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      debugPrint('[Auth] social SDK login started');
      final token = await getToken();
      if (token == null) {
        debugPrint('[Auth] social SDK login cancelled');
        return null;
      }
      if (token.trim().isEmpty) {
        throw StateError('소셜 로그인 토큰이 비어 있습니다.');
      }

      debugPrint('[Auth] social SDK token acquired');
      // FCM 권한 요청은 로그인 이후에 처리한다. 기기 정보는 먼저 보낸다.
      final deviceFields = await ref
          .read(authPushRegistrationProvider)
          .collectLoginFields(includePushToken: false);
      debugPrint('[Auth] BeatIt server login started');
      final result = await _authenticateOrKeepRestore(
        () => authenticate(token, deviceFields, isRestore),
        isRestore: isRestore,
        retryWithRestore: () => _loginWithSocial(
          getToken: () async => token,
          authenticate: authenticate,
          isRestore: true,
        ),
      );

      await ref
          .read(authTokenStorageProvider)
          .saveTokens(
            accessToken: result.session.accessToken,
            refreshToken: result.refreshToken,
          );
      debugPrint('[Auth] BeatIt session saved');

      _startTokenRefreshListener();
      // 소셜 로그인 완료 이후 FCM 토큰이 준비되면 별도 API로 등록한다.
      unawaited(_retryPushRegistration(result.session.accessToken));
      return result.session;
    });
  }

  void _startTokenRefreshListener() {
    ref.read(authPushRegistrationProvider).startTokenRefreshListener((
      token,
    ) async {
      final tokenStorage = ref.read(authTokenStorageProvider);
      final accessToken = await tokenStorage.readAccessToken();
      if (accessToken == null || accessToken.isEmpty) return;

      final registration = await ref
          .read(authPushRegistrationProvider)
          .registrationForRefreshedToken(token);
      if (registration == null) return;

      // 토큰 정보를 가져오는 중 로그아웃한 경우에는 전송하지 않는다.
      if (await tokenStorage.readAccessToken() != accessToken) return;
      await ref.read(authApiProvider).registerPushToken(registration);
    });
  }

  Future<void> _retryPushRegistration(String accessToken) async {
    await Future<void>.delayed(const Duration(seconds: 5));
    await _registerPushAfterRestore(accessToken);
  }

  Future<void> _registerPushAfterRestore(String restoredAccessToken) async {
    try {
      final registration = await ref
          .read(authPushRegistrationProvider)
          .collectLoginFields();
      if (registration['deviceId'] == null ||
          registration['pushToken'] == null) {
        return;
      }

      // 재발급 이후 로그인된 사용자가 바뀌었다면 이전 토큰을 등록하지 않는다.
      final currentAccessToken = await ref
          .read(authTokenStorageProvider)
          .readAccessToken();
      if (currentAccessToken != restoredAccessToken) return;

      await ref.read(authApiProvider).registerPushToken(registration);
    } catch (error) {
      // 세션 복구 성공과 푸시 등록 성공은 별개다.
      debugPrint('[AuthPush] registration after restore skipped: $error');
    }
  }

  void markProfileCreated() {
    final session = state.asData?.value;

    if (session == null) {
      return;
    }

    state = AsyncData(session.copyWith(createdProfile: true));
  }

  Future<void> agreeTerms() async {
    await ref
        .read(authApiProvider)
        .agreeTerms(termsVersion: currentTermsVersion);

    final session = state.asData?.value;
    if (session == null) return;
    state = AsyncData(session.copyWith(requiresTermsAgreement: false));
  }

  /// 약관에 동의하지 않은 로그인을 취소한다.
  Future<void> cancelLogin() async {
    final session = state.asData?.value;
    // 정리가 끝나기 전에 다시 로그인하지 못하게 한다.
    state = const AsyncLoading();
    await _clearSession(session);
  }

  Future<void> logout() => _clearSession(state.asData?.value);

  Future<void> _clearSession(AuthSession? currentSession) async {
    final tokenStorage = ref.read(authTokenStorageProvider);

    // 푸시 갱신이 로그아웃 도중 다시 등록되지 않도록 먼저 중지한다.
    await ref.read(authPushRegistrationProvider).stopTokenRefreshListener();

    try {
      // 서버가 Refresh Token을 폐기하고 현재 기기의 푸시 토큰을 비활성화한다.
      await ref.read(authApiProvider).logout();
    } catch (error) {
      // 서버가 이미 세션을 만료시킨 경우에도 기기의 인증 정보는 삭제한다.
      debugPrint('[Auth] server logout failed: $error');
    } finally {
      try {
        final provider = currentSession?.socialProvider;
        if (provider == SocialProvider.google) {
          await ref.read(googleAuthClientProvider).signOut();
        } else if (provider == SocialProvider.naver) {
          await ref.read(naverAuthClientProvider).signOut();
        } else if (provider == SocialProvider.kakao) {
          await ref.read(kakaoAuthClientProvider).signOut();
        }
      } catch (error) {
        // 외부 SDK 세션 정리 실패가 BeatIt 로그아웃을 막아서는 안 된다.
        debugPrint('[Auth] social logout failed: $error');
      } finally {
        // 1. JWT 토큰 및 Keychain/EncryptedSharedPreferences 전체 삭제
        await tokenStorage.deleteTokens();
        await const FlutterSecureStorage().deleteAll();

        // 2. SharedPreferences 로컬 저장 데이터(선택 팀 ID 등) 전체 삭제
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.clear();
        } catch (error) {
          debugPrint('[Auth] clear prefs failed: $error');
        }
        await _clearAppCache();

        ref.invalidate(myPageProvider);

        state = const AsyncData(null);
      }
    }
  }

  Future<void> _clearAppCache() async {
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();

      // OS 임시 캐시 디렉터리 파일 삭제
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list()) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (error) {
      debugPrint('[Auth] clear app cache failed: $error');
    }
  }
}
