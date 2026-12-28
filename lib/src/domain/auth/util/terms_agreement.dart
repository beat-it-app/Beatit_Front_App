import 'package:beatit_front_app/src/domain/auth/model/login/auth_session.dart';
import 'package:beatit_front_app/src/domain/auth/provider/auth_provider.dart';
import 'package:beatit_front_app/src/domain/auth/widget/terms_agreement_bottom_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 약관 동의가 필요하면 바텀시트를 띄운다.
///
/// 동의하지 않고 닫으면 로그인을 취소하고 false를 반환한다.
Future<bool> ensureTermsAgreed({
  required BuildContext context,
  required WidgetRef ref,
  required AuthSession session,
}) async {
  if (!session.requiresTermsAgreement) return true;

  final notifier = ref.read(authProvider.notifier);
  if (await TermsAgreementBottomSheet.show(context)) return true;

  await notifier.cancelLogin();
  return false;
}
