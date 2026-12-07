import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:flutter/material.dart';

import '../../theme/app_radius.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';

enum ButtonVariant {
  primary,
  black,
  white,
  gray,
  darkGray,
  gray1White,
  outlined,
  outlinedGray,
}

enum ButtonWidth {
  small, // width 97
  medium, // width 125
  expand, // width double.infinity
}

enum ButtonHeight {
  small, // height 45
  normal, // height 50
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.height = ButtonHeight.normal,
    this.width = ButtonWidth.expand,
    this.isLoading = false,
    this.isDisabled = false,
  });

  final String text;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final ButtonHeight height;
  final ButtonWidth width;
  final bool isLoading;
  final bool isDisabled;

  bool get _isDisabled => isDisabled || onPressed == null || isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // 처리 중(isLoading)에도 글자는 그대로 두고 비활성 스타일만 적용한다.
    final child = Text(text, style: FontStyles.semi16);

    final button = switch (variant) {
      ButtonVariant.primary => FilledButton(
        onPressed: _isDisabled ? null : onPressed,
        style: _sizeStyle.merge(
          FilledButton.styleFrom(
            foregroundColor: AppColor.white,
            disabledForegroundColor: colors.onSurfaceVariant,
          ),
        ),
        child: child,
      ),
      ButtonVariant.black => FilledButton(
        onPressed: _isDisabled ? null : onPressed,
        style: _sizeStyle.merge(
          FilledButton.styleFrom(
            backgroundColor: colors.brightness == Brightness.dark
                ? AppColor.gray2
                : colors.secondary,
            foregroundColor: colors.brightness == Brightness.dark
                ? AppColor.white
                : colors.onSecondary,
            // null이면 테마의 비활성 색상 사용
            disabledBackgroundColor: colors.brightness == Brightness.dark
                ? AppColor.gray1
                : null,
            disabledForegroundColor: colors.brightness == Brightness.dark
                ? AppColor.gray4
                : null,
          ),
        ),
        child: child,
      ),
      ButtonVariant.white => FilledButton(
        onPressed: _isDisabled ? null : onPressed,
        style: _sizeStyle.merge(
          FilledButton.styleFrom(
            backgroundColor: colors.surface,
            foregroundColor: context.grays.gray4,
          ),
        ),
        child: child,
      ),
      ButtonVariant.gray => FilledButton(
        onPressed: _isDisabled ? null : onPressed,
        style: _sizeStyle.merge(
          FilledButton.styleFrom(
            backgroundColor: context.grays.gray8,
            foregroundColor: context.grays.gray4,
          ),
        ),
        child: child,
      ),
      ButtonVariant.darkGray => FilledButton(
        onPressed: _isDisabled ? null : onPressed,
        style: _sizeStyle.merge(
          FilledButton.styleFrom(
            backgroundColor: context.grays.gray1,
            foregroundColor: context.colors.surface,
          ),
        ),
        child: child,
      ),
      ButtonVariant.gray1White => FilledButton(
        onPressed: _isDisabled ? null : onPressed,
        style: _sizeStyle.merge(
          FilledButton.styleFrom(
            backgroundColor: colors.brightness == Brightness.dark
                ? AppColor.gray2
                : AppColor.gray1,
            foregroundColor: AppColor.white,
          ),
        ),
        child: child,
      ),
      ButtonVariant.outlined => OutlinedButton(
        onPressed: _isDisabled ? null : onPressed,
        style: _sizeStyle,
        child: child,
      ),
      ButtonVariant.outlinedGray => OutlinedButton(
        onPressed: _isDisabled ? null : onPressed,
        style: _sizeStyle.merge(
          OutlinedButton.styleFrom(
            backgroundColor: colors.surface,
            foregroundColor: colors.onSurface,
            side: BorderSide(color: context.grays.gray7, width: 1),
          ),
        ),
        child: child,
      ),
    };

    return SizedBox(width: width.value, height: height.value, child: button);
  }

  ButtonStyle get _sizeStyle {
    return ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, height.value)),
      fixedSize: WidgetStatePropertyAll(Size.fromHeight(height.value)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

extension on ButtonWidth {
  double get value {
    return switch (this) {
      ButtonWidth.small => 97,
      ButtonWidth.medium => 125,
      ButtonWidth.expand => double.infinity,
    };
  }
}

extension on ButtonHeight {
  double get value {
    return switch (this) {
      ButtonHeight.small => 45,
      ButtonHeight.normal => 50,
    };
  }
}
