import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';
import 'package:beatit_front_app/src/core/widgets/buttons/app_button.dart';
import 'package:beatit_front_app/src/core/widgets/inputs/app_text_field.dart';
import 'package:beatit_front_app/src/core/widgets/popups/app_popup.dart';
import 'package:flutter/material.dart';

enum AppReportReason {
  abuse('욕설·비방'),
  obscenity('음란·폭력'),
  harassment('괴롭힘'),
  spam('스팸·광고'),
  other('기타');

  const AppReportReason(this.label);

  final String label;
}

/// 게시물, 댓글 등에서 신고 버튼을 눌렀을 때 공통으로 사용하는 신고 페이지.
class AppReportPage extends StatefulWidget {
  const AppReportPage({super.key});

  @override
  State<AppReportPage> createState() => _AppReportPageState();
}

class _AppReportPageState extends State<AppReportPage> {
  final TextEditingController _otherReasonController = TextEditingController();
  AppReportReason? _selectedReason;

  bool get _canSubmit {
    if (_selectedReason == AppReportReason.other) {
      return _otherReasonController.text.trim().isNotEmpty;
    }
    return _selectedReason != null;
  }

  @override
  void dispose() {
    _otherReasonController.dispose();
    super.dispose();
  }

  // TODO: 신고 API가 준비되면 완료 팝업을 띄우기 전에 연결
  Future<void> _submit() async {
    await AppPopup.show(
      context,
      title: '신고가 접수되었습니다.',
      content: '관리자가 24시간 안에\n검토합니다.',
      warningType: WarningType.circle,
      confirmVariant: ButtonVariant.gray1White,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppTopAppBar.backOnly(
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: AppSpacing.x24),
                      Text(
                        '빗잇 신고센터',
                        style: FontStyles.bold34.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x10),
                      Text(
                        '해당 회원이 신고 대상에 해당하는지 확인하여 주시기 바랍니다. '
                        '신고자 정보 및 신고 내용은 신고 대상에게 공개되지 않습니다.',
                        style: FontStyles.med14.copyWith(
                          color: context.grays.gray5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x20),
                      Text(
                        '사용자를 신고하는 이유를 선택해주세요.',
                        style: FontStyles.bold18.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x10),
                      for (final reason in AppReportReason.values)
                        _ReportReasonItem(
                          label: reason.label,
                          isSelected: _selectedReason == reason,
                          onTap: () => setState(() => _selectedReason = reason),
                        ),
                      if (_selectedReason == AppReportReason.other)
                        Padding(
                          padding: const EdgeInsets.only(left: AppSpacing.x28),
                          child: AppTextField(
                            controller: _otherReasonController,
                            hintText: '기타 사유를 입력해주세요',
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.x24),
                    ],
                  ),
                ),
              ),
              AppButton(
                text: '신고하기',
                onPressed: _submit,
                isDisabled: !_canSubmit,
              ),
              const SizedBox(height: AppSpacing.x16),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportReasonItem extends StatelessWidget {
  const _ReportReasonItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.x10),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? colors.primary : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? colors.primary : context.grays.gray6,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.circle, size: 8, color: AppColor.white)
                    : null,
              ),
              const SizedBox(width: AppSpacing.x10),
              Text(
                label,
                style: FontStyles.med16.copyWith(color: colors.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
