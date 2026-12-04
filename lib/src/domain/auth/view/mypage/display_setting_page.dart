import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';

import '../../../../core/theme/theme_mode_provider.dart';

class DisplaySettingPage extends ConsumerWidget {
  const DisplaySettingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final currentThemeMode = ref.watch(themeModeProvider);

    final Color darkSelectedOrange = AppColor.beatOrange5;
    final Color darkInactiveToggle = AppColor.gray6;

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
                '화면 설정',
                style: FontStyles.bold34.copyWith(
                  color: colors.onSurface,
                  letterSpacing: -0.68,
                ),
              ),
              const SizedBox(height: AppSpacing.x30),

              // 1. 라이트 모드 카드
              _DisplayModeCard(
                title: '라이트 모드',
                description: '시스템 화면 설정과 상관없이 항상 화면이 라이트 모드로 설정됩니다.',
                svgIconPath: 'assets/icons/auth/sun.svg',
                imagePath: 'assets/images/auth/lightmode.png',
                isSelected: currentThemeMode == ThemeMode.light,
                selectedColor: isDark ? context.grays.gray1 : null,
                selectedTextColor: isDark ? AppColor.black : null,
                switchActiveColor: isDark ? context.colors.primary : null,
                switchInactiveColor: isDark ? darkInactiveToggle : null,
                switchCheckColor: isDark ? context.colors.primary : null,
                onTap: () {
                  ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.light);
                },
              ),
              const SizedBox(height: AppSpacing.x16),

              // 2. 다크 모드 카드
              _DisplayModeCard(
                title: '다크 모드',
                description: '시스템 화면 설정과 상관없이 항상 화면이 다크 모드로 설정됩니다.',
                svgIconPath: 'assets/icons/auth/night.svg',
                imagePath: 'assets/images/auth/darkmode.png',
                isSelected: currentThemeMode == ThemeMode.dark,
                selectedColor: isDark ? darkSelectedOrange : null,
                selectedTextColor: isDark ? AppColor.black : null,
                switchActiveColor: isDark ? context.colors.primary : null,
                switchInactiveColor: isDark ? darkInactiveToggle : null,
                switchCheckColor: isDark ? context.colors.primary : null,
                onTap: () {
                  ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.dark);
                },
              ),
              const SizedBox(height: AppSpacing.x16),

              // 3. 시스템 화면 모드 카드
              _DisplayModeCard(
                title: '시스템 화면 모드',
                description: '시스템 화면 설정에 따라 화면 모드가 설정됩니다.',
                svgIconPath: 'assets/icons/auth/system.svg',
                imagePath: 'assets/images/auth/systemmode.png',
                isSelected: currentThemeMode == ThemeMode.system,
                selectedColor: isDark ? darkSelectedOrange : null,
                selectedTextColor: isDark ? AppColor.black : null,
                switchActiveColor: isDark ? context.colors.primary : null,
                switchInactiveColor: isDark ? darkInactiveToggle : null,
                switchCheckColor: isDark ? context.colors.primary : null,
                onTap: () {
                  ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.system);
                },
              ),
              const SizedBox(height: AppSpacing.x30),
            ],
          ),
        ),
      ),
    );
  }
}

class _DisplayModeCard extends StatelessWidget {
  final String title;
  final String description;
  final String svgIconPath;
  final String imagePath;
  final bool isSelected;
  final VoidCallback onTap;

  // 다크모드 전용 커스텀 색상 옵션
  final Color? selectedColor;
  final Color? selectedTextColor;
  final Color? switchActiveColor;
  final Color? switchInactiveColor;
  final Color? switchCheckColor;

  const _DisplayModeCard({
    required this.title,
    required this.description,
    required this.svgIconPath,
    required this.imagePath,
    required this.isSelected,
    required this.onTap,
    this.selectedColor,
    this.selectedTextColor,
    this.switchActiveColor,
    this.switchInactiveColor,
    this.switchCheckColor,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final Color darkAccent = selectedColor ?? AppColor.beatOrange5;

    final borderColor = isSelected
        ? (isDark ? AppColor.beatOrange1 : context.colors.primary)
        : context.grays.gray7;
    final headerBgColor = isSelected
        ? (isDark ? darkAccent : context.colors.primary.withOpacity(0.08))
        : context.grays.gray8;
    final headerTextColor = isSelected
        ? (isDark ? (selectedTextColor ?? AppColor.black) : colors.onSurface)
        : colors.onSurface;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1.0),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 카드 상단 헤더 (SVG 아이콘 + 타이틀 + 토글 스위치) ──
              Container(
                color: headerBgColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      svgIconPath,
                      width: 20,
                      height: 20,
                      colorFilter: ColorFilter.mode(
                        headerTextColor,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      title,
                      style: FontStyles.semi18.copyWith(color: headerTextColor),
                    ),
                    const Spacer(),

                    // 토글 스위치 형태
                    _CustomSwitch(
                      value: isSelected,
                      activeColor: isDark ? switchActiveColor : null,
                      inactiveColor: isDark ? switchInactiveColor : null,
                      checkColor: isDark ? switchCheckColor : null,
                      onChanged: (_) => onTap(),
                    ),
                  ],
                ),
              ),

              Padding(
                // 💡 하단(bottom) 패딩을 0으로 주어 이미지가 카드 바닥에 딱 붙도록 설정
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x16,
                  AppSpacing.x16,
                  AppSpacing.x16,
                  0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // 1. 하단 패딩 없이 바닥에 완전히 밀착되는 이미지
                    SizedBox(
                      width: 110,
                      height: 140,
                      child: Image.asset(imagePath, fit: BoxFit.contain),
                    ),

                    const SizedBox(width: AppSpacing.x20),

                    // 2. 위쪽으로 붙는 설명 텍스트 (하단 여백 16 유지)
                    Expanded(
                      child: SizedBox(
                        height: 140,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.x10,
                            bottom: AppSpacing.x16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                description,
                                style: FontStyles.med15.copyWith(
                                  color: context.grays.gray4,
                                  height: 1.45,
                                ),
                              ),
                              const Spacer(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 커스텀 색상을 지원하는 체크 스위치 버튼
class _CustomSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? thumbColor;
  final Color? checkColor;

  const _CustomSwitch({
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.thumbColor,
    this.checkColor,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color resolvedActive = isDark
        ? (activeColor ?? context.colors.primary)
        : context.colors.primary;
    final Color resolvedInactive = isDark
        ? (inactiveColor ?? context.grays.gray6)
        : context.grays.gray6;
    final Color resolvedCheck = isDark
        ? (checkColor ?? context.colors.primary)
        : context.colors.primary;

    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: value ? resolvedActive : resolvedInactive,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: thumbColor ?? Colors.white,
            ),
            child: value
                ? Icon(Icons.check, size: 14, color: resolvedCheck)
                : null,
          ),
        ),
      ),
    );
  }
}
