import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/network/block_api.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';
import 'package:beatit_front_app/src/core/widgets/bottomsheets/app_profile_bottomsheet.dart';
import 'package:beatit_front_app/src/domain/etc/view/picture_preview_page.dart';
import 'package:beatit_front_app/src/domain/team/model/team_member_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TeamBlockListPage extends ConsumerStatefulWidget {
  const TeamBlockListPage({
    super.key,
    this.members = const [],
    this.onUnblocked,
  });

  final List<TeamMemberModel> members;
  final ValueChanged<TeamMemberModel>? onUnblocked;

  @override
  ConsumerState<TeamBlockListPage> createState() => _TeamBlockListPageState();
}

class _TeamBlockListPageState extends ConsumerState<TeamBlockListPage> {
  List<BlockedUserModel> _blockedUsers = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchBlockedUsers();
    });
  }

  Future<void> _fetchBlockedUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await ref.read(blockApiProvider).getBlockedUsers();
      if (!mounted) return;
      setState(() {
        _blockedUsers = list;
        _isLoading = false;
      });
    } on BlockApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = '차단 목록을 불러오지 못했습니다.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openProfile(BlockedUserModel user) async {
    final isBlocked = await AppProfileBottomSheet.show(
      context,
      name: user.name,
      userPublicId: user.userPublicId,
      isBlocked: true,
      onViewProfile: (source) =>
          PicturePreviewPage.openProfile(context, source),
      profileImageUrl: user.profileImageUrl,
    );
    if (isBlocked != false || !mounted) return;

    setState(() {
      _blockedUsers = _blockedUsers
          .where((item) => item.userPublicId != user.userPublicId)
          .toList();
    });

    final matchedMember = widget.members.cast<TeamMemberModel?>().firstWhere(
      (m) => m?.userPublicId == user.userPublicId,
      orElse: () => null,
    );
    if (matchedMember != null) {
      widget.onUnblocked?.call(matchedMember);
    }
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
                child: RefreshIndicator(
                  onRefresh: _fetchBlockedUsers,
                  child: _buildBody(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Center(
            child: Text(
              _errorMessage!,
              style: FontStyles.med16.copyWith(color: context.colors.error),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _fetchBlockedUsers,
              child: const Text('다시 시도'),
            ),
          ),
        ],
      );
    }

    if (_blockedUsers.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Center(
            child: Text(
              '차단한 멤버가 없습니다.',
              style: FontStyles.med16.copyWith(color: context.grays.gray5),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: AppSpacing.x16),
      itemCount: _blockedUsers.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.x16),
      itemBuilder: (_, index) {
        final user = _blockedUsers[index];
        return _BlockedUserItem(user: user, onTap: () => _openProfile(user));
      },
    );
  }
}

class _BlockedUserItem extends StatelessWidget {
  const _BlockedUserItem({required this.user, required this.onTap});

  static const double _profileImageSize = 56;
  static const String _fallbackAsset =
      'assets/images/team/team_view_profile.png';

  final BlockedUserModel user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = user.profileImageUrl;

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
            child: Text(
              user.name,
              style: FontStyles.semi20.copyWith(
                color: context.colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
