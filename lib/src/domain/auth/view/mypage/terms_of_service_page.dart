import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:beatit_front_app/src/core/extensions/app_gray_colors.dart';
import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';

import 'open_source_license_page.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppTopAppBar.backOnly(
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.x16),
              Text(
                '서비스 약관',
                style: FontStyles.bold34.copyWith(
                  color: colors.onSurface,
                  letterSpacing: -0.68,
                ),
              ),
              const SizedBox(height: AppSpacing.x24),

              // 1. 서비스 이용약관 동의 아코디언
              const _TermsExpansionTile(
                title: '[필수] 서비스 이용약관 동의',
                initiallyExpanded: true,
                child: _ServiceTermsContent(),
              ),

              const SizedBox(height: AppSpacing.x16),

              // 2. 개인정보 수집·이용 안내 아코디언
              const _TermsExpansionTile(
                title: '[필수] 개인정보 수집·이용 안내',
                initiallyExpanded: false,
                child: _PrivacyTermsContent(),
              ),

              const SizedBox(height: AppSpacing.x16),

              // 3. 오픈소스 라이선스
              Material(
                color: context.grays.gray8,
                borderRadius: BorderRadius.circular(AppRadius.md),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const OpenSourceLicensePage(),
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x16,
                    ),
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '오픈소스 라이선스',
                          style: FontStyles.bold14.copyWith(
                            color: colors.onSurface,
                            height: 1.0,
                          ),
                        ),
                        SvgPicture.asset(
                          'assets/icons/auth/back.svg',
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                            colors.onSurface,
                            BlendMode.srcIn,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.x30),
            ],
          ),
        ),
      ),
    );
  }
}

class _TermsExpansionTile extends StatefulWidget {
  const _TermsExpansionTile({
    required this.title,
    required this.child,
    this.initiallyExpanded = false,
  });

  final String title;
  final Widget child;
  final bool initiallyExpanded;

  @override
  State<_TermsExpansionTile> createState() => _TermsExpansionTileState();
}

class _TermsExpansionTileState extends State<_TermsExpansionTile> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. 헤더 박스: 접혔을 때나 펼쳤을 때나 항상 4개 꼭짓점 라운딩(AppRadius.md) 유지
        Material(
          color: context.grays.gray8,
          borderRadius: BorderRadius.circular(AppRadius.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x16),
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      widget.title,
                      style: FontStyles.bold14.copyWith(
                        color: colors.onSurface,
                        height: 1.0,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: SvgPicture.asset(
                      'assets/icons/auth/toggle down.svg',
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        colors.onSurface,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 2. 펼쳐진 본문 영역: 테두리 없는 하얀색 배경으로 부드럽게 열림
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Container(
            width: double.infinity,
            color: colors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x4,
              vertical: AppSpacing.x16,
            ),
            child: widget.child,
          ),
          crossFadeState: _isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
          sizeCurve: Curves.easeInOut,
        ),
      ],
    );
  }
}

class _ServiceTermsContent extends StatelessWidget {
  const _ServiceTermsContent();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bodyStyle = FontStyles.med12.copyWith(
      color: !isDark ? context.grays.gray1 : AppColor.white,
      height: 1.65,
      fontSize: 13.0,
    );
    final boldStyle = bodyStyle.copyWith(fontWeight: FontWeight.w700);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('제1조 (목적)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '본 약관은 Beat Labs(이하 "운영자")가 제공하는 Beat It(이하 "빗잇") 모바일 애플리케이션 및 관련 제반 서비스(팀·밴드 관리, 일정 조율, 콘텐츠 공유 등, 이하 "서비스")의 이용과 관련하여, 운영자와 회원 간의 권리, 의무 및 책임사항, 기타 필요한 사항을 규정함을 목적으로 합니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제2조 (약관의 효력 및 변경)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '1. 본 약관은 서비스 화면에 게시하거나 기타의 방법으로 회원에게 알림으로써 효력이 발생합니다.\n'
          '2. 운영자는 관련 법령을 위반하지 않는 범위에서 본 약관을 변경할 수 있으며, 약관을 변경하는 경우 시행일 7일 전부터(회원에게 불리한 변경은 30일 전부터) 변경 내용과 시행일을 앱 공지사항 등을 통해 안내합니다.\n'
          '3. 회원이 변경된 약관에 동의하지 않는 경우 회원 탈퇴를 할 수 있으며, 시행일 이후에도 서비스를 계속 이용하는 경우 변경된 약관에 동의한 것으로 봅니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제3조 (회원가입 및 계정 관리)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '1. 이용자는 본 약관에 동의하고 빗잇이 제공하는 소셜 로그인(구글, 네이버, 카카오, 애플) 연동 절차를 완료함으로써 회원가입을 신청합니다.\n'
          '2. 만 14세 미만은 회원으로 가입할 수 없습니다.\n'
          '3. 회원은 마이페이지를 통해 복수의 소셜 계정을 추가로 연동하여 사용할 수 있습니다.\n'
          '4. 회원은 본인의 소셜 계정 및 로그인 접근 권한을 안전하게 관리할 책임이 있으며, 타인의 정보를 도용하거나 부정한 방법으로 가입한 경우 서비스 이용이 제한될 수 있습니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제4조 (개인정보 보호)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '운영자는 「개인정보 보호법」 등 관계 법령에 따라 회원의 개인정보를 보호하며, 개인정보의 처리에 관한 사항은 별도로 게시하는 개인정보 처리방침에 따릅니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제5조 (서비스의 제공 및 변경·중단)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '1. 운영자는 회원에게 팀(모임) 생성·참여, 일정 조율, 콘텐츠 공유 등의 서비스를 제공합니다.\n'
          '2. 운영자는 서비스 개선을 위해 서비스의 내용을 변경할 수 있으며, 중요한 변경이 있는 경우 사전에 앱 공지사항 등을 통해 안내합니다.\n'
          '3. 운영자는 설비 점검·교체, 장애, 천재지변 등 부득이한 사유가 있는 경우 서비스 제공을 일시적으로 중단할 수 있으며, 이 경우 사전에(부득이한 경우 사후에) 안내합니다.\n'
          '4. 운영자가 서비스를 종료하려는 경우 종료일 30일 전까지 앱 공지사항 등을 통해 안내합니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제6조 (팀 운영 및 콘텐츠의 관리)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '1. 회원은 서비스 내에서 팀(모임)을 생성하거나 기존 팀에 참여하여 일정, 이미지, 텍스트, 채팅 메시지 등의 콘텐츠를 업로드 및 공유할 수 있습니다.\n'
          '2. 회원이 빗잇에 업로드한 콘텐츠의 저작권은 해당 회원에게 귀속됩니다. 단, 팀 공간 내에 공유된 콘텐츠는 원활한 팀 운영을 위해 소속 팀원들에게 함께 표시됩니다.\n'
          '3. 회원은 타인의 지식재산권이나 초상권, 개인정보를 침해하는 콘텐츠를 업로드해서는 안 되며, 이로 인해 발생하는 법적 책임은 회원 본인에게 있습니다.\n'
          '4. 운영자는 회원의 콘텐츠를 서비스 제공(저장, 전송, 팀 내 표시 및 화면 크기에 맞춘 변환 등)에 필요한 범위에서만 이용하며, 그 외의 목적으로 이용하려는 경우 회원의 별도 동의를 받습니다. 이 권한은 회원이 해당 콘텐츠를 삭제하거나 회원 탈퇴가 완료되면 종료됩니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제7조 (회원의 의무 및 금지 행위)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '회원은 서비스 내에서 다음 각 호의 행위를 하거나 다음 각 호에 해당하는 콘텐츠를 게시·전송하여서는 안 됩니다.\n'
          '1. 타인의 정보를 도용하거나 허위 정보를 등록하는 행위\n'
          '2. 욕설, 비방, 혐오, 차별적 표현을 게시하는 행위\n'
          '3. 음란하거나 폭력적인 콘텐츠를 게시하는 행위\n'
          '4. 다른 회원을 괴롭히거나 위협하거나 불쾌감을 주는 행위\n'
          '5. 타인의 명예, 저작권 등 권리를 침해하는 콘텐츠를 게시하는 행위\n'
          '6. 광고·스팸 등 서비스 목적에 맞지 않는 콘텐츠를 반복적으로 게시하는 행위\n'
          '7. 서비스를 이용하여 법령에 위반되는 행위를 하거나 이를 돕는 행위\n'
          '8. 서비스의 운영을 방해하거나 시스템에 비정상적으로 접근하는 행위',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제8조 (불쾌한 콘텐츠 및 악성 이용자에 대한 무관용 원칙)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '1. 운영자는 제7조에 해당하는 불쾌한 콘텐츠와 이를 게시하거나 다른 회원을 괴롭히는 악성 이용자를 일절 용납하지 않습니다(무관용 원칙).\n'
          '2. 운영자는 욕설 등 부적절한 표현이 자동으로 가려지도록 필터링 기능을 운영합니다.\n'
          '3. 회원은 앱 내 신고 기능을 통해 부적절한 콘텐츠를 운영자에게 신고할 수 있습니다.\n'
          '4. 회원은 앱 내 차단 기능을 통해 부적절한 콘텐츠를 즉시 보이지 않게 하고, 해당 콘텐츠를 게시한 회원으로부터 알림을 받지 않을 수 있습니다. 차단 시 해당 내용은 운영자에게도 전달됩니다.\n'
          '5. 운영자는 신고 또는 차단이 접수된 날로부터 24시간 이내에 이를 검토하며, 위반이 확인된 경우 해당 콘텐츠를 삭제하고 이를 게시한 회원의 서비스 이용을 정지하거나 서비스에서 퇴출합니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제9조 (팀 삭제, 팀 탈퇴 및 회원 탈퇴)', style: boldStyle),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: '1. '),
              TextSpan(text: '팀 삭제: ', style: boldStyle),
              const TextSpan(
                text:
                    '팀장(관리자) 권한을 가진 회원은 팀을 삭제할 수 있으며, 삭제 시 해당 팀의 모든 데이터는 복구할 수 없게 소멸됩니다.\n',
              ),
              const TextSpan(text: '2. '),
              TextSpan(text: '팀 탈퇴 및 회원 탈퇴 유예 기간: ', style: boldStyle),
              const TextSpan(
                text:
                    '회원은 언제든지 마이페이지를 통해 팀 탈퇴 또는 회원 탈퇴를 요청할 수 있습니다. 단, 실수로 인한 데이터 유실을 방지하기 위해 탈퇴 요청 시점으로부터 ',
              ),
              TextSpan(text: '7일간의 보류(유예) 기간', style: boldStyle),
              const TextSpan(
                text:
                    '이 적용되며, 이 기간에는 탈퇴를 철회할 수 있습니다. 7일이 경과하면 모든 데이터와 혜택이 영구적으로 소멸됩니다.',
              ),
            ],
          ),
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제10조 (서비스 이용의 제한)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '1. 회원이 본 약관을 위반하거나 서비스의 정상적인 운영을 방해하는 경우, 운영자는 사전 통지 후(긴급한 경우 사후 통지) 해당 회원의 계정을 정지하거나 서비스 이용을 제한할 수 있습니다.\n'
          '2. 제8조에 따른 불쾌한 콘텐츠 게시 또는 악성 행위가 확인된 경우, 운영자는 사전 통지 없이 즉시 해당 콘텐츠를 삭제하고 회원의 서비스 이용을 정지하거나 서비스에서 퇴출할 수 있습니다.\n'
          '3. 회원은 이용 제한에 대해 onbeat.it@gmail.com으로 이의를 제기할 수 있습니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제11조 (책임의 제한)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '1. 운영자는 천재지변, 회원의 귀책사유, 제3자(소셜 로그인 제공자, 통신사 등)의 서비스 장애 등 운영자의 고의 또는 과실 없이 발생한 손해에 대하여 책임을 지지 않습니다.\n'
          '2. 운영자는 회원이 게시한 콘텐츠의 내용과 회원 간에 발생한 분쟁에 대하여 운영자의 고의 또는 과실이 없는 한 책임을 지지 않습니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제12조 (준거법 및 분쟁 해결)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '본 약관과 서비스 이용에 관한 분쟁은 대한민국 법령에 따르며, 분쟁이 발생한 경우 「민사소송법」에 따른 관할 법원에서 해결합니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('제13조 (문의처)', style: boldStyle),
        const SizedBox(height: 4),
        Text(
          '서비스 이용에 관한 문의는 onbeat.it@gmail.com으로 하실 수 있습니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),

        Text('• 시행일자: 2026년 12월 13일 (버전 v1.2.0)', style: boldStyle),
      ],
    );
  }
}

class _PrivacyTermsContent extends StatelessWidget {
  const _PrivacyTermsContent();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bodyStyle = FontStyles.med12.copyWith(
      color: !isDark ? context.grays.gray1 : AppColor.white,
      height: 1.8,
      fontSize: 13.0,
    );
    final boldStyle = bodyStyle.copyWith(fontWeight: FontWeight.w700);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '빗잇(Beat It)은 회원가입, 팀 서비스 제공 및 원활한 서비스 운영에 필요한 최소한의 개인정보를 아래와 같이 수집·이용합니다. 아래 정보는 서비스 이용 계약의 체결 및 이행을 위해 처리합니다(「개인정보 보호법」 제15조제1항제4호).',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),
        Text('1. 수집 항목, 이용 목적 및 보유 기간', style: boldStyle),
        const SizedBox(height: AppSpacing.x8),
        const _PrivacyTable(),
        const SizedBox(height: AppSpacing.x12),
        Text(
          '※ 닉네임, 프로필 사진, 팀 공간에 공유한 콘텐츠는 같은 팀의 팀원에게 표시됩니다.',
          style: FontStyles.med11.copyWith(
            color: !isDark ? context.grays.gray1 : AppColor.white,
            height: 1.5,
            fontSize: 13.0,
          ),
        ),
        const SizedBox(height: AppSpacing.x20),
        Text('2. 탈퇴 보류(유예) 기간 및 파기', style: boldStyle),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(
                text: '1. 회원이 탈퇴를 요청하면, 실수로 인한 계정 및 데이터 유실을 막기 위해 탈퇴 요청일로부터 ',
              ),
              TextSpan(text: '7일 동안 개인정보를 분리 보관(탈퇴 보류 상태)', style: boldStyle),
              const TextSpan(text: '하며, 이 기간에는 탈퇴를 철회할 수 있습니다.'),
            ],
          ),
          style: bodyStyle,
        ),
        Text(
          '2. 7일의 보류 기간이 끝나면 개인정보와 서비스 이용 데이터는 복구할 수 없는 방법으로 즉시 파기됩니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),
        Text('3. 처리 위탁 및 국외 이전', style: boldStyle),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(
                text:
                    '서비스 운영을 위해 Amazon Web Services(서버·저장소·이미지 전송), Google Firebase(푸시 알림), Gmail(이메일 발송)에 개인정보 처리를 위탁하며, 이 중 일부는 국외에서 처리됩니다. 수탁자, 이전 국가, 이전 항목 등 자세한 내용은 ',
              ),
              TextSpan(text: '개인정보 처리방침', style: boldStyle),
              const TextSpan(text: '에서 확인할 수 있습니다.'),
            ],
          ),
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),
        Text('4. 필수 항목 미제공 시', style: boldStyle),
        Text(
          '필수 항목은 서비스 제공에 꼭 필요한 정보로, 제공하지 않으면 빗잇 회원가입 및 팀 서비스 이용이 불가능합니다. 프로필 사진은 등록하지 않아도 서비스를 이용할 수 있습니다.',
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: '자세한 내용은 '),
              TextSpan(
                text: '개인정보 처리방침',
                style: bodyStyle.copyWith(decoration: TextDecoration.underline),
              ),
              const TextSpan(text: '에서 확인하실 수 있습니다.'),
            ],
          ),
          style: bodyStyle,
        ),
        const SizedBox(height: AppSpacing.x16),
        Text('• 시행일자: 2026년 12월 13일 (버전 v1.2.0)', style: boldStyle),
      ],
    );
  }
}

typedef _PrivacyItem = ({String collection, String purpose, String retention});

const _privacyItems = <_PrivacyItem>[
  (
    collection:
        '[필수] 소셜 계정 고유 식별자(ID), 이메일 주소, '
        '소셜 로그인 제공자 정보(구글·네이버·카카오·애플)',
    purpose:
        '회원 가입 및 본인 식별, 소셜 계정 추가 연동, '
        '계정 보호, 중요 고지사항 전달',
    retention: '회원 탈퇴 요청 후 7일의 보류 기간이 지나면 즉시 파기',
  ),
  (
    collection: '[필수] 닉네임 / [선택] 프로필 사진',
    purpose: '서비스 내 프로필 구성 및 소속 팀원 간 식별',
    retention:
        '회원 탈퇴 요청 후 7일의 보류 기간이 지나면 즉시 파기 '
        '(프로필 사진은 삭제 시 즉시 파기)',
  ),
  (
    collection:
        '[서비스 이용 시 생성] 소속 팀 및 팀 내 역할, '
        '회원이 등록·업로드한 일정·이미지·텍스트',
    purpose: '팀 생성·참여, 일정 조율, 콘텐츠 공유',
    retention:
        '회원 탈퇴 요청 후 7일의 보류 기간이 지나면 즉시 파기 '
        '(팀 삭제 시 해당 팀 데이터 즉시 파기)',
  ),
  (
    collection: '[자동 수집] 푸시 알림 토큰',
    purpose: '앱 푸시 알림 발송',
    retention: '회원 탈퇴 요청 후 7일의 보류 기간이 지나면 즉시 파기',
  ),
  (
    collection:
        '[자동 수집] 서비스 이용 기록, 접속 로그(접속 IP 주소, 접속 일시), '
        '기기 정보(OS 종류·버전, 앱 버전, 기기 식별자), 앱 설정 정보',
    purpose:
        '서비스 부정 이용 방지, 오류 확인(고객 지원) '
        '및 서비스 품질 개선',
    retention: '수집일로부터 6개월 보관 후 파기',
  ),
];

class _PrivacyTable extends StatefulWidget {
  const _PrivacyTable();

  @override
  State<_PrivacyTable> createState() => _PrivacyTableState();
}

class _PrivacyTableState extends State<_PrivacyTable> {
  static const _tableWidth = 420.0;

  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerStyle = FontStyles.bold14.copyWith(
      color: !isDark ? context.grays.gray1 : AppColor.white,
      fontSize: 12.0,
    );
    final bodyStyle = FontStyles.bold14.copyWith(
      color: !isDark ? context.grays.gray4 : AppColor.gray5,
      height: 1.3,
      fontSize: 12.0,
    );

    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: AppSpacing.x8),
        child: Container(
          width: _tableWidth,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x12,
            vertical: AppSpacing.x10,
          ),
          decoration: BoxDecoration(
            color: context.grays.gray8,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            children: [
              _PrivacyTableRow(
                values: const ['수집 항목', '이용 목적', '보유 및 이용 기간'],
                style: headerStyle,
              ),
              for (final item in _privacyItems) ...[
                const SizedBox(height: AppSpacing.x12),
                _PrivacyTableRow(
                  values: [item.collection, item.purpose, item.retention],
                  style: bodyStyle,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyTableRow extends StatelessWidget {
  const _PrivacyTableRow({required this.values, required this.style});

  final List<String> values;
  final TextStyle style;

  static const _flex = [3, 3, 3];

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < values.length; index++) ...[
          Expanded(
            flex: _flex[index],
            child: Text(values[index], style: style),
          ),
          if (index != values.length - 1) const SizedBox(width: AppSpacing.x8),
        ],
      ],
    );
  }
}
