import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/dropdowns/app_dropdown_list.dart';
import 'package:beatit_front_app/src/core/utils/app_date_time_formatter.dart';
import 'package:beatit_front_app/src/domain/chat/model/chat_message_models.dart';
import 'package:beatit_front_app/src/domain/chat/widget/chat_attachment_message_card.dart';
import 'package:beatit_front_app/src/domain/chat/widget/chat_image_message.dart';
import 'package:beatit_front_app/src/domain/chat/widget/chat_image_collage.dart';
import 'package:beatit_front_app/src/domain/chat/widget/chat_link_message_preview.dart';
import 'package:beatit_front_app/src/domain/chat/widget/group_chat_profile.dart';

class ChatMessageItem extends StatelessWidget {
  const ChatMessageItem({
    super.key,
    required this.message,
    this.onImagePressed,
    this.onAttachmentPressed,
    this.showProfile = true,
    this.showSenderName = true,
    this.showTime = true,
    this.showRead = false,
    this.imageGroup = const <ChatMessage>[],
    this.onGroupedImagePressed,
    this.onReport,
    this.onProfileTap,
  });

  final ChatMessage message;
  final VoidCallback? onImagePressed;
  final VoidCallback? onAttachmentPressed;
  final bool showProfile;
  final bool showSenderName;
  final bool showTime;
  final bool showRead;
  final List<ChatMessage> imageGroup;
  final ValueChanged<ChatMessage>? onGroupedImagePressed;

  /// 상대방의 메시지를 길게 눌러 신고할 때 호출한다.
  final ValueChanged<ChatMessage>? onReport;

  /// 상대방의 프로필 사진을 눌렀을 때 호출한다.
  final ValueChanged<ChatMessage>? onProfileTap;

  @override
  Widget build(BuildContext context) {
    if (message.messageType == ChatMessageType.system) {
      return _SystemMessage(message: message);
    }

    if (message.isMine) {
      return _SentMessage(
        message: message,
        onImagePressed: onImagePressed,
        onAttachmentPressed: onAttachmentPressed,
        showTime: showTime,
        showRead: showRead,
        imageGroup: imageGroup,
        onGroupedImagePressed: onGroupedImagePressed,
      );
    }

    return _ReceivedMessage(
      message: message,
      onImagePressed: onImagePressed,
      onAttachmentPressed: onAttachmentPressed,
      showProfile: showProfile,
      showSenderName: showSenderName,
      showTime: showTime,
      imageGroup: imageGroup,
      onGroupedImagePressed: onGroupedImagePressed,
      onReport: onReport,
      onProfileTap: onProfileTap,
    );
  }
}

class _ReceivedMessage extends StatelessWidget {
  const _ReceivedMessage({
    required this.message,
    required this.onImagePressed,
    required this.onAttachmentPressed,
    required this.showProfile,
    required this.showSenderName,
    required this.showTime,
    required this.imageGroup,
    required this.onGroupedImagePressed,
    required this.onReport,
    required this.onProfileTap,
  });

  final ChatMessage message;
  final VoidCallback? onImagePressed;
  final VoidCallback? onAttachmentPressed;
  final bool showProfile;
  final bool showSenderName;
  final bool showTime;
  final List<ChatMessage> imageGroup;
  final ValueChanged<ChatMessage>? onGroupedImagePressed;
  final ValueChanged<ChatMessage>? onReport;
  final ValueChanged<ChatMessage>? onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showProfile)
            Semantics(
              container: true,
              button: true,
              label: '${message.senderName} 프로필',
              child: GestureDetector(
                onTap: onProfileTap == null
                    ? null
                    : () => onProfileTap!(message),
                child: _ChatProfileImage(
                  imageUrl: message.profileImageUrl,
                  size: 36,
                ),
              ),
            )
          else
            const SizedBox(width: 36),
          const SizedBox(width: AppSpacing.x8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showSenderName) ...[
                  Text(
                    message.senderName,
                    style: FontStyles.med12.copyWith(
                      color: context.grays.black,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: _MessageContent(
                        message: message,
                        isMine: false,
                        imageGroup: imageGroup,
                        onGroupedImagePressed: onGroupedImagePressed,
                        onImagePressed: onImagePressed,
                        onAttachmentPressed: onAttachmentPressed,
                        onReport: onReport,
                      ),
                    ),
                    if (showTime) ...[
                      const SizedBox(width: AppSpacing.x8),
                      _MessageTime(createdAt: message.createdAt),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SentMessage extends StatelessWidget {
  const _SentMessage({
    required this.message,
    required this.onImagePressed,
    required this.onAttachmentPressed,
    required this.showTime,
    required this.showRead,
    required this.imageGroup,
    required this.onGroupedImagePressed,
  });

  final ChatMessage message;
  final VoidCallback? onImagePressed;
  final VoidCallback? onAttachmentPressed;
  final bool showTime;
  final bool showRead;
  final List<ChatMessage> imageGroup;
  final ValueChanged<ChatMessage>? onGroupedImagePressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (showTime) ...[
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (showRead)
                  Text(
                    '읽음',
                    style: FontStyles.med12.copyWith(
                      color: context.grays.gray5,
                    ),
                  ),
                const SizedBox(width: AppSpacing.x4),
                _MessageTime(createdAt: message.createdAt),
              ],
            ),
            const SizedBox(width: AppSpacing.x8),
          ],
          Flexible(
            child: _MessageContent(
              message: message,
              isMine: true,
              imageGroup: imageGroup,
              onGroupedImagePressed: onGroupedImagePressed,
              onImagePressed: onImagePressed,
              onAttachmentPressed: onAttachmentPressed,
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageContent extends StatelessWidget {
  const _MessageContent({
    required this.message,
    required this.isMine,
    required this.imageGroup,
    required this.onGroupedImagePressed,
    required this.onImagePressed,
    required this.onAttachmentPressed,
    this.onReport,
  });

  final ChatMessage message;
  final bool isMine;
  final List<ChatMessage> imageGroup;
  final ValueChanged<ChatMessage>? onGroupedImagePressed;
  final VoidCallback? onImagePressed;
  final VoidCallback? onAttachmentPressed;
  final ValueChanged<ChatMessage>? onReport;

  VoidCallback? get _reportMessage =>
      onReport == null ? null : () => onReport!(message);

  @override
  Widget build(BuildContext context) {
    switch (message.messageType) {
      case ChatMessageType.image:
      case ChatMessageType.video:
      case ChatMessageType.file:
        final kind = ChatAttachmentMessageCard.kindFor(
          messageType: message.messageType,
          fileName: ChatAttachmentMessageCard.resolveFileName(message),
          mimeType: message.attachmentMimeType,
        );
        if (kind == ChatAttachmentKind.image && imageGroup.length > 1) {
          return _ChatImageGrid(
            messages: imageGroup,
            onPressed: onGroupedImagePressed,
            onReport: onReport,
          );
        }
        if (kind == ChatAttachmentKind.image) {
          return _MessageMenuOnLongPress(
            onReport: _reportMessage,
            child: ChatImageMessage(
              imageUrl: message.content,
              onTap: onImagePressed,
            ),
          );
        }
        return _MessageMenuOnLongPress(
          onReport: _reportMessage,
          child: ChatAttachmentMessageCard(
            message: message,
            onTap: onAttachmentPressed,
          ),
        );
      case ChatMessageType.text:
      case ChatMessageType.unknown:
        final uri = _wholeMessageUri(message.content);
        if (uri == null) {
          return _MessageMenuOnLongPress(
            copyContent: message.content,
            onReport: _reportMessage,
            child: _isEmojiOnly(message.content)
                ? Text(
                    message.content.trim(),
                    style: const TextStyle(fontSize: 60, height: 1.2),
                  )
                : _MessageBubble(content: message.content, isMine: isMine),
          );
        }
        return Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _MessageMenuOnLongPress(
              copyContent: message.content,
              onReport: _reportMessage,
              child: _MessageBubble(content: message.content, isMine: isMine),
            ),
            const SizedBox(height: AppSpacing.x8),
            ChatLinkMessagePreview(uri: uri),
          ],
        );
      case ChatMessageType.system:
        return const SizedBox.shrink();
    }
  }

  static final RegExp _emojiPattern = RegExp(
    // unicode 모드에서는 유효한 패턴이며, 린트 오탐만 무시합니다.
    // ignore: valid_regexps
    r'^(?:\p{Extended_Pictographic}|(?:\p{Regional_Indicator}){2}|[#*0-9]\uFE0F?\u20E3)',
    unicode: true,
  );

  /// 이모지만 1~3개로 이루어진 메시지인지 확인합니다.
  bool _isEmojiOnly(String content) {
    final text = content.trim();
    if (text.isEmpty) return false;
    final clusters = text.characters;
    if (clusters.length > 3) return false;
    return clusters.every(_emojiPattern.hasMatch);
  }

  Uri? _wholeMessageUri(String content) {
    final uri = Uri.tryParse(content.trim());
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return uri;
  }
}

/// 메시지를 길게 누르면 복사하기, 신고하기 중 사용할 수 있는 항목을 보여 줍니다.
class _MessageMenuOnLongPress extends StatelessWidget {
  const _MessageMenuOnLongPress({
    required this.child,
    this.copyContent,
    this.onReport,
  });

  final Widget child;
  final String? copyContent;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final content = copyContent;
    final report = onReport;
    if (content == null && report == null) return child;

    return AppDropdownList(
      width: 152,
      showPressedCheck: false,
      alignmentOffset: const Offset(0, 42),
      items: [
        if (content != null)
          AppDropdownItem(
            label: '복사하기',
            svgLink: 'assets/icons/chat/copy.svg',
            svgAtEnd: true,
            onPressed: () => Clipboard.setData(ClipboardData(text: content)),
          ),
        if (report != null)
          AppDropdownItem(
            label: '신고하기',
            svgLink: 'assets/icons/core/report.svg',
            svgAtEnd: true,
            svgSize: 20,
            onPressed: report,
          ),
      ],
      triggerBuilder: (context, controller) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: controller.open,
        child: child,
      ),
    );
  }
}

class _SystemMessage extends StatelessWidget {
  const _SystemMessage({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
        child: Text(
          message.content,
          textAlign: TextAlign.center,
          style: FontStyles.semi14.copyWith(color: context.grays.gray4),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.content, required this.isMine});

  final String content;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.x8,
        horizontal: AppSpacing.x12,
      ),
      decoration: BoxDecoration(
        color: isMine
            ? AppColor.beatOrange1
            : !isDark
            ? AppColor.gray8
            : AppColor.gray1,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(AppRadius.xxl),
          topRight: const Radius.circular(AppRadius.xxl),
          bottomLeft: Radius.circular(isMine ? AppRadius.xxl : 0),
          bottomRight: Radius.circular(isMine ? 0 : AppRadius.xxl),
        ),
      ),
      child: Text(
        content,
        style: FontStyles.med16.copyWith(
          color: isMine ? AppColor.white : context.grays.black,
          height: 1.35,
        ),
      ),
    );
  }
}

class _MessageTime extends StatelessWidget {
  const _MessageTime({required this.createdAt});

  final DateTime createdAt;

  @override
  Widget build(BuildContext context) {
    return Text(
      AppDateTimeFormatter.formatTime(createdAt),
      style: FontStyles.med12.copyWith(color: context.grays.gray5),
    );
  }
}

class _ChatProfileImage extends StatelessWidget {
  const _ChatProfileImage({required this.imageUrl, required this.size});

  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;
    return GroupChatProfile(
      imageUrls: hasImage ? <String>[imageUrl!] : const <String>[],
      size: size,
    );
  }
}

/// 연속 전송된 사진만 묶어 보여 주는 기존 메시지 위젯의 확장입니다.
class _ChatImageGrid extends StatelessWidget {
  const _ChatImageGrid({
    required this.messages,
    required this.onPressed,
    this.onReport,
  });

  final List<ChatMessage> messages;
  final ValueChanged<ChatMessage>? onPressed;
  final ValueChanged<ChatMessage>? onReport;

  @override
  Widget build(BuildContext context) {
    return ChatImageCollage(
      itemCount: messages.length,
      itemBuilder: (context, index) => _MessageMenuOnLongPress(
        onReport: onReport == null ? null : () => onReport!(messages[index]),
        child: InkWell(
          onTap: () => onPressed?.call(messages[index]),
          child: Image.network(
            messages[index].content,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.broken_image_outlined, color: context.grays.gray5),
          ),
        ),
      ),
    );
  }
}
