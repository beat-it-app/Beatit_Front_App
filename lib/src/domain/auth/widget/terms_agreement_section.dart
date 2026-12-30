import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/domain/auth/view/auth/privacy_consent_page.dart';
import 'package:beatit_front_app/src/domain/auth/view/auth/service_consent_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 약관 동의 바텀시트와 회원가입 화면이 함께 사용하는 동의 항목.
class TermsAgreementSection extends StatelessWidget {
  const TermsAgreementSection({
    super.key,
    required this.isAgeConfirmed,
    required this.isTermsAgreed,
    required this.onAgeConfirmedChanged,
    required this.onTermsAgreedChanged,
  });

  final bool isAgeConfirmed;
  final bool isTermsAgreed;
  final ValueChanged<bool> onAgeConfirmedChanged;
  final ValueChanged<bool> onTermsAgreedChanged;

  Future<void> _openTerms(BuildContext context) async {
    final isAgreed = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const ServiceConsentPage()));

    if (context.mounted && isAgreed == true) {
      onTermsAgreedChanged(true);
    }
  }

  void _openPrivacy(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PrivacyConsentPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _AgreementRow(
          text: '만 14세 이상입니다.',
          isChecked: isAgeConfirmed,
          onTap: () => onAgeConfirmedChanged(!isAgeConfirmed),
        ),
        _AgreementRow(
          text: '서비스 이용약관',
          isChecked: isTermsAgreed,
          onTap: () => onTermsAgreedChanged(!isTermsAgreed),
          onDetailTap: () => _openTerms(context),
        ),
        _AgreementRow(
          text: '개인정보 수집·이용 안내',
          onTap: () => _openPrivacy(context),
          onDetailTap: () => _openPrivacy(context),
        ),
      ],
    );
  }
}

class _AgreementRow extends StatelessWidget {
  const _AgreementRow({
    required this.text,
    required this.onTap,
    this.isChecked,
    this.onDetailTap,
  });

  final String text;
  final VoidCallback onTap;

  /// null이면 동의가 필요 없는 안내 항목이다.
  final bool? isChecked;
  final VoidCallback? onDetailTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isChecked = this.isChecked;

    return SizedBox(
      height: 32,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Row(
                children: [
                  if (isChecked != null) ...[
                    const SizedBox(width: AppSpacing.x4),
                    SvgPicture.asset(
                      'assets/icons/check/check_on.svg',
                      colorFilter: ColorFilter.mode(
                        isChecked ? colors.primary : context.grays.gray6,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x8),
                  ],
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        text: text,
                        children: [
                          if (isChecked != null)
                            TextSpan(
                              text: ' (필수)',
                              style: TextStyle(color: colors.primary),
                            ),
                        ],
                      ),
                      style: FontStyles.semi14.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onDetailTap != null)
            InkWell(
              onTap: onDetailTap,
              borderRadius: BorderRadius.circular(16),
              child: const SizedBox(
                width: 32,
                height: 32,
                child: Icon(Icons.chevron_right, size: 24),
              ),
            ),
        ],
      ),
    );
  }
}
