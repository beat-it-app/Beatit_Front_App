import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/buttons/app_button.dart';
import 'package:beatit_front_app/src/core/widgets/inputs/app_field_message.dart';
import 'package:beatit_front_app/src/domain/auth/api/auth_api.dart';
import 'package:beatit_front_app/src/domain/auth/provider/auth_provider.dart';
import 'package:beatit_front_app/src/domain/auth/widget/terms_agreement_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TermsAgreementBottomSheet extends ConsumerStatefulWidget {
  const TermsAgreementBottomSheet({super.key});

  /// 약관 동의가 서버에 저장되면 true, 동의하지 않고 닫으면 false를 반환한다.
  static Future<bool> show(BuildContext context) async {
    final isAgreed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => const TermsAgreementBottomSheet(),
    );
    return isAgreed ?? false;
  }

  @override
  ConsumerState<TermsAgreementBottomSheet> createState() =>
      _TermsAgreementBottomSheetState();
}

class _TermsAgreementBottomSheetState
    extends ConsumerState<TermsAgreementBottomSheet> {
  bool _isAgeConfirmed = false;
  bool _isTermsAgreed = false;
  bool _isSubmitting = false;
  String? _errorText;

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      await ref.read(authProvider.notifier).agreeTerms();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = error is AuthApiException
            ? error.message
            : '약관 동의 중 오류가 발생했습니다.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final canSubmit = _isAgeConfirmed && _isTermsAgreed && !_isSubmitting;

    return PopScope(
      canPop: !_isSubmitting,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x20,
          AppSpacing.x30,
          AppSpacing.x20,
          AppSpacing.x16,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '약관 동의하기',
                style: FontStyles.bold26.copyWith(color: colors.onSurface),
              ),
              const SizedBox(height: AppSpacing.x20),
              TermsAgreementSection(
                isAgeConfirmed: _isAgeConfirmed,
                isTermsAgreed: _isTermsAgreed,
                onAgeConfirmedChanged: (value) =>
                    setState(() => _isAgeConfirmed = value),
                onTermsAgreedChanged: (value) =>
                    setState(() => _isTermsAgreed = value),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: AppSpacing.x12),
                AppFieldMessage(text: _errorText!, isError: true),
              ],
              const SizedBox(height: AppSpacing.x60),
              AppButton(text: '확인', onPressed: canSubmit ? _submit : null),
            ],
          ),
        ),
      ),
    );
  }
}
