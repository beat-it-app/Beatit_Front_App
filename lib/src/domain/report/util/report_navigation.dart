import 'package:beatit_front_app/src/core/widgets/report/app_report_page.dart';
import 'package:beatit_front_app/src/domain/report/api/report_api.dart';
import 'package:beatit_front_app/src/domain/report/model/report_target_type.dart';
import 'package:beatit_front_app/src/domain/report/provider/report_api_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 신고 페이지를 열고 신고 API를 연결한다.
///
/// 신고 대상이 이미 삭제되어 이전 화면을 새로고침해야 하면 true를 반환한다.
Future<bool> openReportPage({
  required BuildContext context,
  required WidgetRef ref,
  required ReportTargetType targetType,
  required int targetId,
}) async {
  final api = ref.read(reportApiProvider);
  final messenger = ScaffoldMessenger.of(context);
  var isTargetNotFound = false;

  Future<AppReportResult> submit(AppReportReason reason, String? detail) async {
    try {
      await api.createReport(
        targetType: targetType,
        targetId: targetId,
        reason: reason.apiValue,
        detail: detail,
      );
      return AppReportResult.submitted;
    } on ReportApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      isTargetNotFound = error.isTargetNotFound;
      return error.isTargetNotFound || error.isDuplicated
          ? AppReportResult.unavailable
          : AppReportResult.failed;
    }
  }

  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => AppReportPage(onSubmit: submit)),
  );
  return isTargetNotFound;
}
