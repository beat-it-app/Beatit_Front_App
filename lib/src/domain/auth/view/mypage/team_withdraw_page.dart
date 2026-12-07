import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';
import 'package:beatit_front_app/src/core/widgets/buttons/app_button.dart';
import 'package:beatit_front_app/src/core/widgets/popups/app_popup.dart';

import '../../api/withdrawal_api.dart';
import '../../provider/mypage_provider.dart';
import '../../../team/util/team_exit_navigation.dart';

class TeamWithdrawPage extends ConsumerStatefulWidget {
  const TeamWithdrawPage({super.key});

  @override
  ConsumerState<TeamWithdrawPage> createState() => _TeamWithdrawPageState();
}

class _TeamWithdrawPageState extends ConsumerState<TeamWithdrawPage> {
  bool _isLoading = true;
  bool _isWithdrawing = false;
  bool _isConfirmed = false;

  int _fileCount = 0;
  int _sharedMusicCount = 0;
  int _scheduleCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchInfo();
  }

  Future<void> _fetchInfo() async {
    try {
      final info = await ref
          .read(withdrawalApiProvider)
          .getTeamWithdrawalInfo();
      debugPrint('✅ [TeamWithdrawalInfo]: $info');
      if (mounted) {
        setState(() {
          _fileCount = (info['fileCount'] as num?)?.toInt() ?? 0;
          _sharedMusicCount = (info['sharedMusicCount'] as num?)?.toInt() ?? 0;
          _scheduleCount = (info['scheduleCount'] as num?)?.toInt() ?? 0;
          _isLoading = false;
        });
      }
    } catch (e, st) {
      debugPrint('❌ [TeamWithdrawalInfo Error]: $e\n$st');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleWithdraw() async {
    final confirmed = await AppPopup.show(
      context,
      title: '정말 탈퇴하시겠습니까?',
      content: '탈퇴 시, 해당 팀 활동 데이터를\n영구적으로 사용하실 수 없습니다.',
      pointColor: AppColor.white,
      warningType: WarningType.circle,
      warningColor: context.colors.primary,
      contentType: ContentType.small,
      buttonNum: ButtonNum.two,
      buttonSymmetric: ButtonSymmetric.horizontal,
      confirmText: '확인',
      cancelText: '취소',
    );

    if (confirmed != true || !mounted || _isWithdrawing) return;

    setState(() => _isWithdrawing = true);

    try {
      await ref.read(withdrawalApiProvider).withdrawTeam();

      if (!mounted) return;

      await returnToTeamEntry(context, ref);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isWithdrawing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final team = ref.watch(myPageProvider).data?.team;
    final teamName = team?.name ?? '팀';

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppTopAppBar.backOnly(
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.x20),
                    RichText(
                      text: TextSpan(
                        style: FontStyles.bold34.copyWith(
                          color: colors.onSurface,
                          height: 1.25,
                        ),
                        children: [
                          TextSpan(text: "'$teamName'를\n"),
                          TextSpan(
                            text: '탈퇴',
                            style: TextStyle(color: context.colors.primary),
                          ),
                          const TextSpan(text: '하실건가요?'),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x10),
                    Text(
                      '밴드를 탈퇴하면 해당 팀 페이지 게시글, 채팅 등 모든 활동 정보가 삭제되며, 사용 불가합니다.',
                      style: FontStyles.med16.copyWith(
                        color: context.grays.gray5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x30),

                    // 💡 안내 카드 1: 팀 누적 데이터 (assets/icons/auth/data.svg)
                    _InfoCard(
                      svgPath: 'assets/icons/auth/data.svg',
                      title: '팀 누적 데이터를 사용할 수 없어요.',
                      descriptionWidget: RichText(
                        text: TextSpan(
                          style: FontStyles.med14.copyWith(
                            color: context.grays.gray3,
                            height: 1.4,
                          ),
                          children: [
                            const TextSpan(text: '내가 업로드한 파일 '),
                            TextSpan(
                              text: '$_fileCount개',
                              style: TextStyle(color: context.colors.primary),
                            ),
                            const TextSpan(text: ', 공유한 악보·음원 '),
                            TextSpan(
                              text: '$_sharedMusicCount개',
                              style: TextStyle(color: context.colors.primary),
                            ),
                            const TextSpan(text: ', 함께한 일정 '),
                            TextSpan(
                              text: '$_scheduleCount회',
                              style: TextStyle(color: context.colors.primary),
                            ),
                            const TextSpan(text: ' 모두 조회할 수 없어요.'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x12),

                    // 💡 안내 카드 2: 기능 접근 (assets/icons/auth/donot_touch.svg)
                    _InfoCard(
                      svgPath: 'assets/icons/auth/donot_touch.svg',
                      title: '팀 기능에 접근할 수 없어요.',
                      descriptionWidget: RichText(
                        text: TextSpan(
                          style: FontStyles.med14.copyWith(
                            color: context.grays.gray3,
                            height: 1.4,
                          ),
                          children: [
                            const TextSpan(
                              text: '팀 일정 및 캘린더 접근, 팀 클라우드 파일 다운로드가 ',
                            ),
                            TextSpan(
                              text: '불가능',
                              style: TextStyle(color: context.colors.primary),
                            ),
                            const TextSpan(text: '해요.'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x12),

                    // 💡 안내 카드 3: 작성 권한 (assets/icons/auth/pencil_prohibit.svg)
                    _InfoCard(
                      svgPath: 'assets/icons/auth/pencil_prohibit.svg',
                      title: '팀 작성 권한이 중단 돼요.',
                      descriptionWidget: RichText(
                        text: TextSpan(
                          style: FontStyles.med14.copyWith(
                            color: context.grays.gray3,
                            height: 1.4,
                          ),
                          children: [
                            const TextSpan(
                              text: '합주실/연습실 후기 열람 및 작성 혜택이 중단돼요. ',
                            ),
                            TextSpan(
                              text: '작성한 게시글과 파일은 자동 삭제 되지 않으며 탈퇴 후 수정이 불가능해요.',
                              style: TextStyle(color: context.colors.primary),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x30),

                    // 유의사항 확인 체크박스 (assets/icons/check/check.svg)
                    GestureDetector(
                      onTap: () => setState(() => _isConfirmed = !_isConfirmed),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: context.grays.gray8,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Row(
                          children: [
                            // 💡 체크 SVG 아이콘
                            SvgPicture.asset(
                              'assets/icons/check/check.svg',
                              width: 18,
                              height: 18,
                              colorFilter: ColorFilter.mode(
                                _isConfirmed
                                    ? context.colors.primary
                                    : (isDark
                                          ? context.grays.gray4
                                          : context.grays.gray6),
                                BlendMode.srcIn,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '유의사항을 모두 확인했습니다.',
                              style: FontStyles.semi16.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x30),

                    // 탈퇴하기 버튼
                    Theme(
                      data: isDark
                          ? Theme.of(context).copyWith(
                              colorScheme: Theme.of(context).colorScheme
                                  .copyWith(
                                    secondary: AppColor.gray1,
                                    onSecondary: AppColor.white,
                                  ),
                            )
                          : Theme.of(context),
                      child: AppButton(
                        text: '탈퇴하기',
                        variant: ButtonVariant.black,
                        width: ButtonWidth.expand,
                        height: ButtonHeight.normal,
                        isLoading: _isWithdrawing,
                        onPressed: _isConfirmed ? _handleWithdraw : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x24),
                  ],
                ),
              ),
            ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String svgPath;
  final String title;
  final Widget descriptionWidget;

  const _InfoCard({
    required this.svgPath,
    required this.title,
    required this.descriptionWidget,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.x20),
      decoration: BoxDecoration(
        color: context.grays.gray8,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            svgPath,
            width: 36,
            height: 36,
            colorFilter: isDark
                ? ColorFilter.mode(context.grays.gray4, BlendMode.srcIn)
                : null,
          ),
          const SizedBox(width: AppSpacing.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: FontStyles.bold18.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                descriptionWidget,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
