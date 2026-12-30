import 'dart:async';
import 'dart:io';

import 'package:beatit_front_app/src/domain/auth/api/auth_api.dart';
import 'package:flutter/foundation.dart';

/// 로그인 실패 시 토스트에 보여줄 한 줄 메시지.
/// SDK·시스템 예외의 영문 원문은 사용자에게 노출하지 않고 로그로만 남긴다.
String loginErrorMessage(Object error) {
  debugPrint('[Auth] login error: $error');

  // 서버가 내려준 한글 메시지는 그대로 사용한다.
  if (error is AuthApiException && error.message.trim().isNotEmpty) {
    return error.message;
  }
  if (error is SocketException || error is TimeoutException) {
    return '네트워크 연결을 확인한 뒤 다시 시도해주세요.';
  }
  return '로그인에 실패했습니다. 잠시 후 다시 시도해주세요.';
}
