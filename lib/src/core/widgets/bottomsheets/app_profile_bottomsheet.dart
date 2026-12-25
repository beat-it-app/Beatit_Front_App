import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/buttons/app_button.dart';
import 'package:beatit_front_app/src/core/widgets/dropdowns/app_dropdown_list.dart';
import 'package:beatit_front_app/src/core/widgets/popups/app_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 멤버를 눌렀을 때 공통으로 사용하는 프로필 바텀시트.
class AppProfileBottomSheet extends StatelessWidget {
  const AppProfileBottomSheet({
    super.key,
    required this.name,
    required this.isBlocked,
    this.profileImageUrl,
    this.roleLabel,
    this.position,
  });

  static const double _menuButtonSize = 48;
  static const double _profileImageSize = 100;
  static const String _fallbackAsset =
      'assets/images/team/team_view_profile.png';

  final String name;
  final bool isBlocked;
  final String? profileImageUrl;
  final String? roleLabel;
  final String? position;

  /// 차단하면 true, 차단을 해제하면 false, 변경 없이 닫으면 null을 반환한다.
  static Future<bool?> show(
    BuildContext context, {
    required String name,
    required bool isBlocked,
    String? profileImageUrl,
    String? roleLabel,
    String? position,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return showModalBottomSheet<bool>(
      context: context,
      barrierColor: !isDark
          ? Colors.black54
          : AppColor.gray1.withValues(alpha: 0.54),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppProfileBottomSheet(
        name: name,
        isBlocked: isBlocked,
        profileImageUrl: profileImageUrl,
        roleLabel: roleLabel,
        position: position,
      ),
    );
  }

  Future<void> _confirmBlock(BuildContext context) async {
    final confirmed = await AppPopup.show(
      context,
      title: '사용자를 차단하시겠습니까?',
      content: '차단한 사용자는\n차단 목록에서 확인할 수 있습니다.',
      buttonNum: ButtonNum.two,
      warningType: WarningType.circle,
      confirmText: '차단',
      cancelText: '취소',
    );
    if (confirmed == true && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxxl),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x16,
        AppSpacing.x20,
        AppSpacing.x16,
        AppSpacing.x30,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: AppDropdownList(
                anchorWidth: _menuButtonSize,
                alignment: AppDropdownAlignment.right,
                alignmentOffset: const Offset(0, 40),
                items: [
                  if (isBlocked)
                    AppDropdownItem(
                      label: '차단 해제',
                      onPressed: () => Navigator.of(context).pop(false),
                    )
                  else
                    AppDropdownItem(
                      label: '차단하기',
                      onPressed: () => _confirmBlock(context),
                    ),
                ],
                triggerBuilder: (context, controller) => Semantics(
                  button: true,
                  label: '더보기 메뉴',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => controller.isOpen
                        ? controller.close()
                        : controller.open(),
                    child: SizedBox.square(
                      dimension: _menuButtonSize,
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/icons/appbar/menu.svg',
                          width: 20,
                          height: 20,
                          colorFilter: ColorFilter.mode(
                            context.grays.black,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ClipOval(child: _buildProfileImage()),
            const SizedBox(height: AppSpacing.x16),
            Text(
              name,
              textAlign: TextAlign.center,
              style: FontStyles.bold22.copyWith(color: colors.onSurface),
            ),
            if (roleLabel != null || position != null) ...[
              const SizedBox(height: AppSpacing.x10),
              Wrap(
                spacing: AppSpacing.x4,
                runSpacing: AppSpacing.x4,
                children: [
                  if (roleLabel != null)
                    _ProfileTag(
                      label: roleLabel!,
                      backgroundColor: context.grays.gray8,
                    ),
                  if (position != null)
                    _ProfileTag(
                      label: position!,
                      backgroundColor: !isDark
                          ? context.brands.beatOrange6
                          : context.brands.beatOrangeNightContainer,
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.x50),
            // TODO: 프로필 화면이 준비되면 이동 연결
            AppButton(
              text: '프로필 보기',
              variant: ButtonVariant.outlinedGray,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileImage() {
    final fallback = Image.asset(
      _fallbackAsset,
      width: _profileImageSize,
      height: _profileImageSize,
      fit: BoxFit.cover,
    );
    if (profileImageUrl?.trim().isNotEmpty != true) return fallback;

    return Image.network(
      profileImageUrl!,
      width: _profileImageSize,
      height: _profileImageSize,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class _ProfileTag extends StatelessWidget {
  const _ProfileTag({required this.label, required this.backgroundColor});

  final String label;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x10,
        vertical: AppSpacing.x4,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        label,
        style: FontStyles.med14.copyWith(color: context.grays.black),
      ),
    );
  }
}
