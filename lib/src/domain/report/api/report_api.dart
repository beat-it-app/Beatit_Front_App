import 'package:beatit_front_app/src/domain/report/model/report_target_type.dart';
import 'package:dio/dio.dart';

class ReportApiException implements Exception {
  const ReportApiException(this.message, {this.code});

  final String message;
  final String? code;

  bool get isTargetNotFound => code == 'REPORT-001';

  bool get isDuplicated => code == 'REPORT-004';

  @override
  String toString() => message;
}

class ReportApi {
  const ReportApi(this._dio);

  final Dio _dio;

  Future<void> createReport({
    required ReportTargetType targetType,
    required int targetId,
    required String reason,
    String? detail,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/reports',
        data: {
          'targetType': targetType.apiValue,
          'targetId': targetId,
          'reason': reason,
          'detail': ?detail,
        },
      );
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  ReportApiException _mapError(DioException error) {
    final data = error.response?.data;
    final code = data is Map ? data['status']?.toString() : null;
    final message = data is Map ? data['message']?.toString() : null;

    return ReportApiException(switch (code) {
      'REPORT-001' => '삭제되었거나 찾을 수 없는 콘텐츠예요.',
      'REPORT-004' => '이미 신고한 콘텐츠예요.',
      _ => message ?? '신고를 접수하지 못했습니다.',
    }, code: code);
  }
}
