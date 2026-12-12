import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// 공유할 웹 주소(끝에 슬래시 없이). env.json의 WEB_BASE_URL을 사용한다.
const _webBaseUrl = String.fromEnvironment(
  'WEB_BASE_URL',
  defaultValue: 'https://beatit-front-p998nlen3-beat-it-lab.vercel.app',
);

/// 기기 공유 시트를 띄워 공연 웹 링크를 공유한다.
/// [invitation]이 true면 모바일 초대장, false면 공연 상세 주소를 공유한다.
Future<void> sharePerformanceLink(
  BuildContext context, {
  required String publicId,
  required String title,
  bool invitation = false,
}) async {
  if (_webBaseUrl.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('공유 링크 주소가 설정되지 않았습니다.')));
    return;
  }

  final path = invitation
      ? '/performances/$publicId/invitation'
      : '/performances/$publicId';
  final size = MediaQuery.sizeOf(context);
  await SharePlus.instance.share(
    ShareParams(
      uri: Uri.parse('$_webBaseUrl$path'),
      title: title,
      // iPad에서 공유 시트를 띄울 기준 위치.
      sharePositionOrigin: Rect.fromLTWH(size.width / 2, size.height / 2, 1, 1),
    ),
  );
}
