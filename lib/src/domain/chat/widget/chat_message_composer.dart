import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/dropdowns/app_dropdown_list.dart';

class ChatMessageComposer extends StatefulWidget {
  const ChatMessageComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSend,
    required this.onFilePressed,
    required this.onMediaPressed,
    this.hintText = '대화 시작하기',
    this.enabled = true,
    this.canSend = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSend;
  final VoidCallback onFilePressed;
  final VoidCallback onMediaPressed;
  final String hintText;
  final bool enabled;
  final bool canSend;

  @override
  State<ChatMessageComposer> createState() => _ChatMessageComposerState();
}

class _ChatMessageComposerState extends State<ChatMessageComposer> {
  bool get _canSend =>
      widget.enabled &&
      widget.canSend &&
      widget.controller.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleTextChanged);
  }

  @override
  void didUpdateWidget(covariant ChatMessageComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleTextChanged);
      widget.controller.addListener(_handleTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleTextChanged);
    super.dispose();
  }

  void _handleTextChanged() {
    if (mounted) setState(() {});
  }

  void _send() {
    if (!_canSend) return;
    widget.onSend(widget.controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final inputTheme = theme.inputDecorationTheme;
    final inputBackground =
        inputTheme.fillColor ?? colors.surfaceContainerHighest;
    final hintColor = inputTheme.hintStyle?.color ?? colors.onSurfaceVariant;

    // The send/attachment buttons belong to the same tap region as the
    // TextField. Otherwise the TextField's onTapOutside treats pressing Send
    // as a tap away and dismisses the keyboard before the next message.
    return TextFieldTapRegion(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44, maxHeight: 120),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: inputBackground,
                  borderRadius: BorderRadius.circular(AppRadius.xxxl),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    5.0,
                    AppSpacing.x4,
                    AppSpacing.x12,
                    AppSpacing.x4,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppDropdownList(
                        width: 156,
                        alignmentOffset: const Offset(0, 8),
                        showPressedCheck: false,
                        items: [
                          AppDropdownItem(
                            label: '파일',
                            onPressed: widget.onFilePressed,
                            svgLink: 'assets/icons/chat/folder.svg',
                          ),
                          AppDropdownItem(
                            label: '이미지/영상',
                            onPressed: widget.onMediaPressed,
                            svgLink: 'assets/icons/chat/picture.svg',
                          ),
                        ],
                        triggerBuilder: (context, menuController) {
                          return SizedBox(
                            width: 36,
                            height: 36,
                            child: Material(
                              color: !isDark ? AppColor.white : AppColor.gray6,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: widget.enabled
                                    ? menuController.open
                                    : null,
                                child: Center(
                                  child: SvgPicture.asset(
                                    'assets/icons/chat/plus.svg',
                                    colorFilter: ColorFilter.mode(
                                      AppColor.gray1,
                                      BlendMode.srcIn,
                                    ),
                                    width: 30,
                                    height: 30,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: AppSpacing.x8),
                      Expanded(
                        child: TextField(
                          controller: widget.controller,
                          focusNode: widget.focusNode,
                          enabled: widget.enabled,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          minLines: 1,
                          maxLines: 5,
                          cursorColor: colors.primary,
                          style: FontStyles.med16.copyWith(
                            color: colors.onSurface,
                            height: 1.3,
                          ),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            filled: false,
                            hintText: widget.hintText,
                            hintStyle: FontStyles.med16.copyWith(
                              color: hintColor,
                              height: 1.3,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.x8,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                          ),
                          // Outside the composer (e.g. the chat history),
                          // dismiss the keyboard. Send stays inside the region.
                          onTapOutside: (_) {
                            widget.focusNode.unfocus();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.x8),
          _SendButton(enabled: _canSend, onPressed: _send),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      enabled: enabled,
      label: '메시지 보내기',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: enabled
              ? AppColor.beatOrange1
              : !isDark
              ? AppColor.gray6
              : AppColor.gray1,
          shape: BoxShape.circle,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            customBorder: const CircleBorder(),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/chat/send.svg',
                width: 26,
                height: 26,
                colorFilter: ColorFilter.mode(
                  !isDark
                      ? AppColor.white
                      : enabled
                      ? AppColor.white
                      : AppColor.gray3,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
