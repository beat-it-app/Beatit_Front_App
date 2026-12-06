import 'dart:io';

import 'package:flutter/material.dart';
import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/domain/chat/provider/chat_room_provider.dart';
import 'package:beatit_front_app/src/domain/chat/widget/chat_image_collage.dart';

/// 여러 사진을 하나의 업로드 중 채팅 카드로 표시합니다.
/// 서버에는 사진별 메시지가 전송되지만, 완료 전에는 분리된 로딩 카드를 보여주지 않습니다.
class ChatPendingImageBatchItem extends StatelessWidget {
  const ChatPendingImageBatchItem({
    super.key,
    required this.batch,
    required this.onRetry,
    required this.onDismiss,
  });

  final ChatImageUploadBatch batch;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // 보낸 메시지(_SentMessage)와 같은 오른쪽 여백
      padding: const EdgeInsets.only(right: AppSpacing.x4),
      child: Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (batch.files.length == 1)
            // 전송 완료 후의 단일 사진(ChatImageMessage)과 같은 크기로 보여줍니다.
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: SizedBox(
                width: 280,
                child: _PendingImageTile(
                  file: batch.files.first,
                  keepAspectRatio: true,
                ),
              ),
            )
          else
            ChatImageCollage(
              itemCount: batch.files.length,
              itemBuilder: (context, index) => _PendingImageTile(
                file: batch.files[index],
              ),
            ),
          const SizedBox(height: AppSpacing.x8),
          Text(
            '${batch.completedCount}/${batch.files.length}장 전송 완료',
            style: FontStyles.med11.copyWith(color: context.grays.gray5),
          ),
          if (!batch.isUploading) ...[
            const SizedBox(height: AppSpacing.x8),
            Text(batch.errorMessage ?? '일부 사진 전송 실패',
                style: FontStyles.med12.copyWith(
                    color: Theme.of(context).colorScheme.error)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: onRetry, child: const Text('재시도')),
                TextButton(onPressed: onDismiss, child: const Text('닫기')),
              ],
            ),
          ],
        ],
      ),
      ),
    );
  }
}

class _PendingImageTile extends StatelessWidget {
  const _PendingImageTile({required this.file, this.keepAspectRatio = false});

  final ChatImageBatchFile file;

  /// true면 원본 비율 그대로, false면 주어진 칸을 채웁니다.
  final bool keepAspectRatio;

  @override
  Widget build(BuildContext context) {
    final done = file.messageId != null;
    final image = Image.file(
      File(file.path),
      width: keepAspectRatio ? 280 : null,
      fit: keepAspectRatio ? BoxFit.fitWidth : BoxFit.cover,
      errorBuilder: (_, _, _) => SizedBox(
        height: keepAspectRatio ? 180 : null,
        child: Icon(Icons.broken_image_outlined, color: context.grays.gray5),
      ),
    );
    return Stack(
      fit: keepAspectRatio ? StackFit.loose : StackFit.expand,
      children: [
        image,
        if (!done)
          Positioned.fill(
            child: ColoredBox(
            color: Theme.of(context)
                .colorScheme.scrim.withValues(alpha: 0.26),
            child: Center(
              child: file.progress > 0
                  ? CircularProgressIndicator(value: file.progress)
                  : Icon(Icons.cloud_upload_outlined,
                      color: context.grays.white),
            ),
          ),
          ),
        if (done)
          Positioned(
            right: 0,
            bottom: 0,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Icon(Icons.check_circle,
                  color: context.grays.white, size: 18),
            ),
          ),
      ],
    );
  }
}
