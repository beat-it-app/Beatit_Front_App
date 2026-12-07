// lib/src/domain/performance/view/performance_invitation_page.dart (또는 해당 다이얼로그 파일)

import 'dart:convert';
import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/domain/performance/model/performance_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// team_invite_dialog의 간격·제목·회색 정보 박스·버튼 배치를 따른다.
Future<void> showPerformanceHostDialog({
  required BuildContext context,
  required String hostName,
  required PerformanceHostContactType contactType,
  required String contact,
}) => showDialog<void>(
  context: context,
  builder: (dialogContext) {
    final bool isDark = Theme.of(dialogContext).brightness == Brightness.dark;
    final isLink = contactType == PerformanceHostContactType.link;

    Future<void> act() async {
      if (isLink) {
        final raw = contact.trim();
        final uri = Uri.tryParse(
          raw.startsWith('http://') || raw.startsWith('https://')
              ? raw
              : 'https://$raw',
        );
        if (uri == null ||
            !uri.hasAuthority ||
            !(await launchUrl(uri, mode: LaunchMode.externalApplication))) {
          if (!dialogContext.mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('링크를 열 수 없습니다.')));
        }
      } else {
        await Clipboard.setData(ClipboardData(text: contact));
        if (!dialogContext.mounted) return;
        Navigator.of(dialogContext).pop();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('연락처가 복사되었습니다.')));
      }
    }

    return Dialog(
      backgroundColor: context.grays.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x20,
            vertical: 33,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '공연 호스트 정보',
                style: FontStyles.bold22.copyWith(color: context.grays.black),
              ),
              const SizedBox(height: AppSpacing.x20),
              Text(
                isLink
                    ? '아래 링크를 클릭해서 호스트에게 공연을 문의하세요.'
                    : '아래 내용을 복사해서 호스트에게 공연을 문의하세요.',
                textAlign: TextAlign.center,
                style: FontStyles.semi16.copyWith(color: context.grays.gray4),
              ),
              const SizedBox(height: AppSpacing.x20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.x16),
                decoration: BoxDecoration(
                  color: isDark ? AppColor.gray8 : context.grays.gray8,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '[$hostName] 문의하기',
                      style: FontStyles.semi16.copyWith(color: AppColor.black),
                    ),
                    const SizedBox(height: AppSpacing.x8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 3.0),
                          child: SvgPicture.asset(
                            isLink
                                ? 'assets/icons/performance/link.svg'
                                : 'assets/icons/performance/call.svg',
                            colorFilter: ColorFilter.mode(
                              context.grays.gray1,
                              BlendMode.srcIn,
                            ),
                            width: 16.0,
                            height: 16.0,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x8),
                        Expanded(
                          child: Text(
                            contact,
                            style: FontStyles.reg16.copyWith(
                              color: isLink
                                  ? AppColor.beatOrange1
                                  : AppColor.black,
                            ),
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x12),
              _DialogActionButton(
                text: isLink ? '링크로 이동' : '연락처 복사',
                iconLink: isLink
                    ? 'assets/icons/performance/link.svg'
                    : 'assets/icons/performance/copy.svg',
                onPressed: act,
                primary: true,
              ),
              const SizedBox(height: AppSpacing.x8),
              _DialogActionButton(
                text: '닫기',
                onPressed: () => Navigator.of(dialogContext).pop(),
                primary: false,
              ),
            ],
          ),
        ),
      ),
    );
  },
);

class _DialogActionButton extends StatelessWidget {
  const _DialogActionButton({
    required this.text,
    required this.onPressed,
    required this.primary,
    this.iconLink,
  });

  final String text;
  final VoidCallback onPressed;
  final bool primary;
  final String? iconLink;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 52,
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: primary ? context.grays.gray1 : context.grays.gray8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconLink != null) ...[
              SvgPicture.asset(
                iconLink!,
                colorFilter: ColorFilter.mode(AppColor.white, BlendMode.srcIn),
                width: 20.0,
                height: 20.0,
              ),
              const SizedBox(width: AppSpacing.x8),
            ],
            Text(
              text,
              style: FontStyles.semi16.copyWith(
                color: primary
                    ? (isDark ? AppColor.white : context.grays.white)
                    : context.grays.gray4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
