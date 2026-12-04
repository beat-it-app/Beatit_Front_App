import 'package:flutter/material.dart';

import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/domain/chat/model/chat_message_models.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/cloud_preview_background.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/select_float_button.dart';

class ChatImagePreviewPage extends StatefulWidget {
  const ChatImagePreviewPage({
    super.key,
    required this.images,
    required this.initialMessageId,
    this.onDownloadPressed,
  });

  final List<ChatMessage> images;
  final int initialMessageId;
  final ValueChanged<ChatMessage>? onDownloadPressed;

  @override
  State<ChatImagePreviewPage> createState() => _ChatImagePreviewPageState();
}

class _ChatImagePreviewPageState extends State<ChatImagePreviewPage> {
  late int _currentIndex = _initialIndex();
  late final PageController _pageController = PageController(
    initialPage: _currentIndex,
  );

  int _initialIndex() {
    final index = widget.images.indexWhere(
      (message) => message.messageId == widget.initialMessageId,
    );
    return index < 0 ? 0 : index;
  }

  ChatMessage get _current => widget.images[_currentIndex];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = widget.onDownloadPressed != null
        ? 66.0 + AppSpacing.x16 + MediaQuery.paddingOf(context).bottom
        : 0.0;

    return Scaffold(
      backgroundColor: context.grays.white,
      appBar: AppTopAppBar.backOnly(
        toolbarHeight: 65,
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: CloudPreviewBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: widget.images.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) {
                final message = widget.images[index];
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final height = constraints.maxHeight;

                    // Keep the cloud preview's bounded, aspect-ratio-safe
                    // rendering. The image fits within both dimensions.
                    return InteractiveViewer(
                      key: ValueKey('chat-image-${message.messageId}'),
                      minScale: 0.5,
                      maxScale: 5,
                      child: SizedBox(
                        width: width,
                        height: height,
                        // 여백을 확대 대상 안쪽에 두어, 확대하면 다운로드 버튼
                        // 아래 영역까지 이미지가 보이게 합니다(클라우드와 동일).
                        child: Padding(
                          padding: EdgeInsets.only(bottom: bottomInset),
                          child: Image.network(
                            message.content,
                            width: width,
                            height: height,
                            fit: BoxFit.contain,
                            loadingBuilder: (context, child, progress) =>
                                progress == null
                                ? child
                                : const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 48,
                                color: context.grays.gray5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            if (widget.onDownloadPressed != null)
              Positioned(
                left: AppSpacing.x16,
                bottom: AppSpacing.x16 + MediaQuery.paddingOf(context).bottom,
                child: CloudSelectionFloatingBar(
                  showDelete: false,
                  showMove: false,
                  showDownload: true,
                  onDeletePressed: () {},
                  onMovePressed: () {},
                  onDownloadPressed: () =>
                      widget.onDownloadPressed?.call(_current),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
