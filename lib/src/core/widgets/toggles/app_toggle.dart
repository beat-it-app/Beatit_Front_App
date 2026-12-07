import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../../extensions/app_theme_extension.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';

class AppToggle extends StatelessWidget {
  const AppToggle({
    super.key,
    required this.text,
    required this.isSelected,
    required this.onChanged,
    this.isEnabled = true,
  });

  final String text;
  final bool isSelected;
  final ValueChanged<bool>? onChanged;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = _AppToggleColors.from(
      context,
      isSelected: isSelected,
      isEnabled: isEnabled,
    );

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: isEnabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isEnabled ? () => onChanged?.call(!isSelected) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x12,
            vertical: 6.0,
          ),
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: colors.border, width: 1.0),
          ),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            style: FontStyles.reg12.copyWith(color: colors.text),
            child: Text(
              text,
              style: FontStyles.reg14.copyWith(color: colors.text),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppToggleColors {
  const _AppToggleColors({
    required this.background,
    required this.border,
    required this.text,
  });

  final Color background;
  final Color border;
  final Color text;

  factory _AppToggleColors.from(
    BuildContext context, {
    required bool isSelected,
    bool isEnabled = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!isEnabled) {
      return _AppToggleColors(
        background: !isDark ? AppColor.white : AppColor.gray2,
        border: !isDark ? context.grays.gray7 : AppColor.gray4,
        text: AppColor.gray6,
      );
    }
    if (isSelected) {
      return _AppToggleColors(
        background: AppColor.beatOrange6,
        border: AppColor.beatOrange2,
        text: AppColor.beatOrange2,
      );
    }

    return _AppToggleColors(
      background: AppColor.white,
      border: context.grays.gray4,
      text: context.grays.gray1,
    );
  }
}
