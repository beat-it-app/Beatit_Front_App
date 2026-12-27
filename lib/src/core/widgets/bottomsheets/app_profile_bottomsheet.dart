import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/buttons/app_button.dart';
import 'package:beatit_front_app/src/core/widgets/dropdowns/app_dropdown_list.dart';
import 'package:beatit_front_app/src/core/widgets/popups/app_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../network/block_api.dart';

/// 멤버를 눌렀을 때 공통으로 사용하는 프로필 바텀시트.
class AppProfileBottomSheet extends ConsumerStatefulWidget {
  const AppProfileBottomSheet({
    super.key,
    required this.name,
    required this.isBlocked,
    required this.onViewProfile,
    this.isMe = false,
    this.userPublicId,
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

  /// '프로필 보기'를 누르면 프로필 사진 주소(없으면 기본 이미지 경로)를 전달한다.
  final ValueChanged<String> onViewProfile;
  final bool isMe;
  final String? userPublicId;
  final String? profileImageUrl;
  final String? roleLabel;
  final String? position;

  /// 차단하면 true, 차단을 해제하면 false, 변경 없이 닫으면 null을 반환한다.
  static Future<bool?> show(
    BuildContext context, {
    required String name,
    required bool isBlocked,
    required ValueChanged<String> onViewProfile,
    bool isMe = false,
    String? userPublicId,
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
        onViewProfile: onViewProfile,
        isMe: isMe,
        userPublicId: userPublicId,
        profileImageUrl: profileImageUrl,
        roleLabel: roleLabel,
        position: position,
      ),
    );
  }

  @override
  ConsumerState<AppProfileBottomSheet> createState() =>
      _AppProfileBottomSheetState();
}

class _AppProfileBottomSheetState extends ConsumerState<AppProfileBottomSheet> {
  bool _isSubmitting = false;

  Future<void> _confirmBlock(BuildContext context) async {
    if (_isSubmitting) return;

    final confirmed = await AppPopup.show(
      context,
      title: '사용자를 차단하시겠습니까?',
      content: '차단한 사용자는\n차단 목록에서 확인할 수 있습니다.',
      buttonNum: ButtonNum.two,
      warningType: WarningType.circle,
      confirmText: '차단',
      cancelText: '취소',
    );
    if (confirmed != true || !mounted) return;

    final targetId = widget.userPublicId?.trim() ?? '';
    if (targetId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('차단할 사용자 정보가 없습니다.')));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final message = await ref.read(blockApiProvider).blockUser(targetId);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on BlockApiException catch (e) {
      if (!mounted) return;
      // 시트에 안내가 가려지지 않도록 닫은 뒤 보여준다.
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _unblock(BuildContext context) async {
    if (_isSubmitting) return;

    final targetId = widget.userPublicId?.trim() ?? '';
    if (targetId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('차단을 해제할 사용자 정보가 없습니다.')));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final message = await ref.read(blockApiProvider).unblockUser(targetId);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(false);
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on BlockApiException catch (e) {
      if (!mounted) return;
      // 시트에 안내가 가려지지 않도록 닫은 뒤 보여준다.
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canShowBlockMenu =
        !widget.isMe &&
        (widget.isBlocked || (widget.userPublicId?.trim().isNotEmpty == true));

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
            if (canShowBlockMenu)
              Align(
                alignment: Alignment.centerRight,
                child: AppDropdownList(
                  anchorWidth: AppProfileBottomSheet._menuButtonSize,
                  alignment: AppDropdownAlignment.right,
                  alignmentOffset: const Offset(0, 40),
                  items: [
                    if (widget.isBlocked)
                      AppDropdownItem(
                        label: _isSubmitting ? '해제 중...' : '차단 해제',
                        onPressed: () {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _unblock(context);
                          });
                        },
                      )
                    else
                      AppDropdownItem(
                        label: _isSubmitting ? '차단 중...' : '차단하기',
                        onPressed: () {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _confirmBlock(context);
                          });
                        },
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
                        dimension: AppProfileBottomSheet._menuButtonSize,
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
              widget.name,
              textAlign: TextAlign.center,
              style: FontStyles.bold22.copyWith(color: colors.onSurface),
            ),
            if (widget.roleLabel != null || widget.position != null) ...[
              const SizedBox(height: AppSpacing.x10),
              Wrap(
                spacing: AppSpacing.x4,
                runSpacing: AppSpacing.x4,
                children: [
                  if (widget.roleLabel != null)
                    _ProfileTag(
                      label: widget.roleLabel!,
                      backgroundColor: context.grays.gray8,
                    ),
                  if (widget.position != null)
                    _ProfileTag(
                      label: widget.position!,
                      backgroundColor: !isDark
                          ? context.brands.beatOrange6
                          : context.brands.beatOrangeNightContainer,
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.x50),
            AppButton(
              text: '프로필 보기',
              variant: ButtonVariant.outlinedGray,
              onPressed: () => widget.onViewProfile(_profileImageSource),
            ),
          ],
        ),
      ),
    );
  }

  String get _profileImageSource {
    final url = widget.profileImageUrl?.trim() ?? '';
    return url.isEmpty ? AppProfileBottomSheet._fallbackAsset : url;
  }

  Widget _buildProfileImage() {
    final fallback = Image.asset(
      AppProfileBottomSheet._fallbackAsset,
      width: AppProfileBottomSheet._profileImageSize,
      height: AppProfileBottomSheet._profileImageSize,
      fit: BoxFit.cover,
    );
    if (widget.profileImageUrl?.trim().isNotEmpty != true) return fallback;

    return Image.network(
      widget.profileImageUrl!,
      width: AppProfileBottomSheet._profileImageSize,
      height: AppProfileBottomSheet._profileImageSize,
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
