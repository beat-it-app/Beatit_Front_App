import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/utils/app_date_time_formatter.dart';
import 'package:beatit_front_app/src/core/utils/should_show_updated_at.dart';
import 'package:flutter/material.dart';

/// 상세 화면의 제목 아래에 작성자 사진, 이름, 작성일을 표시한다.
class AppWriterInfo extends StatelessWidget {
  const AppWriterInfo({
    super.key,
    required this.name,
    this.profileImageUrl,
    this.createdAt,
    this.updatedAt,
  });

  static const double _profileImageSize = 40;
  static const String _fallbackAsset = 'assets/images/auth/profile_orange.png';

  final String name;
  final String? profileImageUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  @override
  Widget build(BuildContext context) {
    final created = createdAt;
    final updated = updatedAt;

    return Row(
      children: [
        SizedBox.square(
          dimension: _profileImageSize,
          child: ClipOval(child: _buildProfileImage()),
        ),
        const SizedBox(width: AppSpacing.x8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: FontStyles.semi14.copyWith(color: context.grays.black),
              ),
              if (created != null) ...[
                const SizedBox(height: AppSpacing.x4),
                Text.rich(
                  TextSpan(
                    text: AppDateTimeFormatter.formatDateTime(created),
                    style: FontStyles.reg12.copyWith(
                      color: context.grays.gray4,
                    ),
                    children: [
                      if (updated != null &&
                          shouldShowUpdatedAt(created, updated))
                        TextSpan(
                          text:
                              ' ｜최종수정일 ${AppDateTimeFormatter.formatDateTime(updated)}',
                          style: FontStyles.reg12.copyWith(
                            color: context.grays.gray5,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileImage() {
    final url = profileImageUrl?.trim() ?? '';
    final fallback = Image.asset(_fallbackAsset, fit: BoxFit.cover);
    if (url.isEmpty) return fallback;

    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
