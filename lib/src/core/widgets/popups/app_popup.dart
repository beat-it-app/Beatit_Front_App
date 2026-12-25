import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/buttons/app_button.dart';
import 'package:beatit_front_app/src/core/widgets/loading/app_loading_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum ButtonNum { one, two }

enum WarningType { none, circle, triangle, folder }

enum ContentType { none, small, large }

enum ButtonSymmetric { horizontal, vertical }

class AppPopup extends StatelessWidget {
  final String title;

  /// 일반 텍스트 content
  final String? content;

  /// 운영진 변경 팝업처럼 이미지, RichText 등 커스텀 UI가 필요할 때 사용
  final Widget? contentWidget;

  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  final ButtonNum buttonNum;
  final ButtonSymmetric buttonSymmetric;
  final WarningType warningType;
  final ContentType contentType;

  /// 경고 아이콘의 배경 색상 (null일 경우 다크모드 gray5, 라이트모드 gray7 적용)
  final Color? warningColor;

  /// 가운데 느낌표(point.svg) 색상 (null일 경우 라이트모드 white, 다크모드 gray5 적용)
  final Color? pointColor;

  final String confirmText;
  final String cancelText;

  /// 확인 버튼의 색상 스타일
  final ButtonVariant confirmVariant;

  /// 지정하면 확인을 눌러도 팝업을 유지한 채 로딩 오버레이를 덮고,
  /// 작업이 끝난 뒤 팝업을 닫는다.
  final Future<void> Function()? confirmTask;

  const AppPopup({
    super.key,
    required this.title,
    this.content,
    this.contentWidget,
    this.onConfirm,
    this.onCancel,
    this.buttonNum = ButtonNum.one,
    this.buttonSymmetric = ButtonSymmetric.horizontal,
    this.warningType = WarningType.none,
    this.contentType = ContentType.small,
    this.warningColor,
    this.pointColor,
    this.confirmText = '확인',
    this.cancelText = '취소',
    this.confirmVariant = ButtonVariant.primary,
    this.confirmTask,
  });

  /// 호출부에서 showDialog를 매번 직접 쓰기 싫을 때 사용하는 helper.
  ///
  /// [confirmTask]에서 발생한 예외는 팝업이 닫힌 뒤 호출부로 다시 던진다.
  static Future<bool?> show(
    BuildContext context, {
    required String title,
    String? content,
    Widget? contentWidget,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    ButtonNum buttonNum = ButtonNum.one,
    ButtonSymmetric buttonSymmetric = ButtonSymmetric.horizontal,
    WarningType warningType = WarningType.none,
    ContentType contentType = ContentType.small,
    Color? warningColor,
    Color? pointColor,
    String confirmText = '확인',
    String cancelText = '취소',
    ButtonVariant confirmVariant = ButtonVariant.primary,
    bool barrierDismissible = true,
    Future<void> Function()? confirmTask,
    ThemeData? theme,
  }) async {
    Object? taskError;
    StackTrace? taskStackTrace;

    Future<void> runTask() async {
      try {
        await confirmTask!();
      } catch (error, stackTrace) {
        taskError = error;
        taskStackTrace = stackTrace;
      }
    }

    final isDark = (theme ?? Theme.of(context)).brightness == Brightness.dark;

    final result = await showDialog<bool>(
      context: context,
      barrierColor: !isDark
          ? Colors.black54
          : AppColor.gray1.withValues(alpha: 0.54),
      barrierDismissible: barrierDismissible,
      builder: (_) {
        final popup = AppPopup(
          title: title,
          content: content,
          contentWidget: contentWidget,
          onConfirm: onConfirm,
          onCancel: onCancel,
          buttonNum: buttonNum,
          buttonSymmetric: buttonSymmetric,
          warningType: warningType,
          contentType: contentType,
          warningColor: warningColor,
          pointColor: pointColor,
          confirmText: confirmText,
          cancelText: cancelText,
          confirmVariant: confirmVariant,
          confirmTask: confirmTask == null ? null : runTask,
        );

        if (theme == null) {
          return popup;
        }

        return Theme(data: theme, child: popup);
      },
    );

    if (taskError != null) {
      Error.throwWithStackTrace(taskError!, taskStackTrace!);
    }
    return result;
  }

  bool get _hasContent {
    if (contentWidget != null) {
      return true;
    }

    if (contentType == ContentType.none) {
      return false;
    }

    return content?.trim().isNotEmpty ?? false;
  }

  Future<void> _handleConfirm(BuildContext context) async {
    final task = confirmTask;
    if (task == null) {
      Navigator.of(context).pop(true);
      onConfirm?.call();
      return;
    }

    final navigator = Navigator.of(context);
    final popupRoute = ModalRoute.of(context);
    onConfirm?.call();
    await AppLoadingOverlay.during(context, task);

    if (popupRoute == null || !popupRoute.isActive) return;
    if (popupRoute.isCurrent) {
      navigator.pop(true);
    } else {
      navigator.removeRoute(popupRoute);
    }
  }

  void _handleCancel(BuildContext context) {
    Navigator.of(context).pop(false);
    onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final screenHeight = MediaQuery.of(context).size.height;

    return Dialog(
      elevation: 0,
      backgroundColor: colorScheme.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.x16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 310,
          maxHeight: screenHeight * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x16,
            AppSpacing.x30,
            AppSpacing.x16,
            AppSpacing.x16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (warningType != WarningType.none) ...[
                _PopupWarningIcon(
                  warningType: warningType,
                  warningColor: warningColor,
                  pointColor: pointColor,
                ),
              ],

              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.x16),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: FontStyles.bold22.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),

              if (_hasContent) ...[
                Flexible(
                  fit: FlexFit.loose,
                  child: SingleChildScrollView(
                    child: _PopupContent(
                      content: content,
                      contentWidget: contentWidget,
                      contentType: contentType,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.x30),

              _PopupButtons(
                buttonNum: buttonNum,
                buttonSymmetric: buttonSymmetric,
                confirmText: confirmText,
                cancelText: cancelText,
                confirmVariant: confirmVariant,
                onConfirm: () => _handleConfirm(context),
                onCancel: () => _handleCancel(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopupWarningIcon extends StatelessWidget {
  final WarningType warningType;
  final Color? warningColor;
  final Color? pointColor;

  const _PopupWarningIcon({
    required this.warningType,
    this.warningColor,
    this.pointColor,
  });

  String? get _assetPath {
    switch (warningType) {
      case WarningType.none:
        return null;
      case WarningType.circle:
        return 'assets/icons/popup/circle.svg';
      case WarningType.triangle:
        return 'assets/icons/popup/triangle.svg';
      case WarningType.folder:
        return 'assets/icons/popup/folder.svg';
    }
  }

  Alignment get _pointAlignment {
    switch (warningType) {
      case WarningType.circle:
        return Alignment.center;
      case WarningType.triangle:
        return const Alignment(-0.01, 0.1);
      case WarningType.folder:
        return const Alignment(0.0, 0.15);
      default:
        return Alignment.center;
    }
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = _assetPath;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (assetPath == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: 60,
      height: 60,
      child: Stack(
        children: [
          Positioned.fill(
            child: SvgPicture.asset(
              assetPath,
              width: 60,
              height: 60,
              colorFilter: ColorFilter.mode(
                warningColor ?? (!isDark ? AppColor.gray7 : AppColor.gray1),
                BlendMode.srcIn,
              ),
            ),
          ),
          Align(
            alignment: _pointAlignment,
            child: SvgPicture.asset(
              'assets/icons/popup/point.svg',
              width: 23,
              height: 23,
              colorFilter: ColorFilter.mode(
                pointColor ?? (!isDark ? AppColor.white : AppColor.gray5),
                BlendMode.srcIn,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PopupContent extends StatelessWidget {
  final String? content;
  final Widget? contentWidget;
  final ContentType contentType;

  const _PopupContent({
    this.content,
    this.contentWidget,
    required this.contentType,
  });

  TextStyle _textStyle(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    switch (contentType) {
      case ContentType.none:
      case ContentType.small:
        return FontStyles.semi16.copyWith(color: colorScheme.onSurfaceVariant);

      case ContentType.large:
        return FontStyles.semi20.copyWith(color: colorScheme.onSurface);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (contentWidget != null) {
      return contentWidget!;
    }

    return Text(
      content ?? '',
      textAlign: TextAlign.center,
      style: _textStyle(context),
    );
  }
}

class _PopupButtons extends StatelessWidget {
  final ButtonNum buttonNum;
  final ButtonSymmetric buttonSymmetric;

  final String confirmText;
  final String cancelText;
  final ButtonVariant confirmVariant;

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _PopupButtons({
    required this.buttonNum,
    required this.buttonSymmetric,
    required this.confirmText,
    required this.cancelText,
    required this.confirmVariant,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    if (buttonNum == ButtonNum.one) {
      return AppButton(
        onPressed: onConfirm,
        variant: confirmVariant,
        text: confirmText,
      );
    }

    if (buttonSymmetric == ButtonSymmetric.vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            onPressed: onConfirm,
            variant: confirmVariant,
            text: confirmText,
          ),
          const SizedBox(height: AppSpacing.x8),
          AppButton(
            onPressed: onCancel,
            variant: ButtonVariant.white,
            text: cancelText,
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: AppButton(
            onPressed: onCancel,
            variant: ButtonVariant.gray,
            text: cancelText,
          ),
        ),
        const SizedBox(width: AppSpacing.x8),
        Expanded(
          child: AppButton(
            onPressed: onConfirm,
            variant: confirmVariant,
            text: confirmText,
          ),
        ),
      ],
    );
  }
}
