import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';
import 'package:beatit_front_app/src/core/widgets/bottomsheets/app_profile_bottomsheet.dart';
import 'package:beatit_front_app/src/domain/team/model/team_member_model.dart';
import 'package:flutter/material.dart';

class TeamBlockListPage extends StatefulWidget {
  const TeamBlockListPage({
    super.key,
    required this.members,
    required this.onUnblocked,
  });

  final List<TeamMemberModel> members;
  final ValueChanged<TeamMemberModel> onUnblocked;

  @override
  State<TeamBlockListPage> createState() => _TeamBlockListPageState();
}

class _TeamBlockListPageState extends State<TeamBlockListPage> {
  // TODO: 차단 목록 조회 API가 준비되면 서버 응답으로 교체
  late final List<TeamMemberModel> _members = [...widget.members];

  Future<void> _openProfile(TeamMemberModel member) async {
    final isBlocked = await AppProfileBottomSheet.show(
      context,
      name: member.name,
      isBlocked: true,
      profileImageUrl: member.profileImageUrl,
      roleLabel: member.roleLabel,
      position: member.displayPosition,
    );
    if (isBlocked != false || !mounted) return;

    setState(() => _members.remove(member));
    widget.onUnblocked(member);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopAppBar.backOnly(
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.x12),
              Text(
                '차단 목록',
                style: FontStyles.bold34.copyWith(
                  color: context.colors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.x20),
              Expanded(
                child: _members.isEmpty
                    ? Center(
                        child: Text(
                          '차단한 멤버가 없습니다.',
                          style: FontStyles.med16.copyWith(
                            color: context.grays.gray5,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: AppSpacing.x16),
                        itemCount: _members.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.x16),
                        itemBuilder: (_, index) {
                          final member = _members[index];
                          return _BlockedMemberItem(
                            member: member,
                            onTap: () => _openProfile(member),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlockedMemberItem extends StatelessWidget {
  const _BlockedMemberItem({required this.member, required this.onTap});

  static const double _profileImageSize = 56;
  static const String _fallbackAsset =
      'assets/images/team/team_view_profile.png';

  final TeamMemberModel member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = member.profileImageUrl;
    final position = member.displayPosition;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        children: [
          SizedBox.square(
            dimension: _profileImageSize,
            child: ClipOval(
              child: imageUrl?.trim().isNotEmpty == true
                  ? Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Image.asset(_fallbackAsset, fit: BoxFit.cover),
                    )
                  : Image.asset(_fallbackAsset, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: AppSpacing.x16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: FontStyles.semi20.copyWith(
                    color: context.colors.onSurface,
                  ),
                ),
                if (position != null)
                  Text(
                    position,
                    style: FontStyles.reg16.copyWith(
                      color: context.grays.gray5,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
