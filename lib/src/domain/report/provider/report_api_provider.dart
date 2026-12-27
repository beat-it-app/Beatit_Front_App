import 'package:beatit_front_app/src/core/network/dio_provider.dart';
import 'package:beatit_front_app/src/domain/report/api/report_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final reportApiProvider = Provider<ReportApi>((ref) {
  return ReportApi(ref.watch(dioProvider));
});
