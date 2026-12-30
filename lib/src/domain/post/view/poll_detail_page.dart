import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/utils/should_show_updated_at.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';
import 'package:beatit_front_app/src/core/widgets/dropdowns/app_dropdown_list.dart';
import 'package:beatit_front_app/src/core/widgets/popups/app_popup.dart';
import 'package:beatit_front_app/src/domain/post/widget/post_comments.dart';
import 'package:beatit_front_app/src/domain/post/widget/poll_selection_box.dart';
import 'package:beatit_front_app/src/domain/post/model/post_detail_models.dart';
import 'package:beatit_front_app/src/domain/post/model/poll_voter.dart';
import 'package:beatit_front_app/src/domain/post/provider/post_api_provider.dart';
import 'package:beatit_front_app/src/domain/post/post_date_time.dart';
import 'package:beatit_front_app/src/domain/post/view/poll_create_page.dart';
import 'package:beatit_front_app/src/domain/post/widget/poll_options_preview_sheet.dart';
import 'package:beatit_front_app/src/domain/post/widget/poll_voters_sheet.dart';
import 'package:beatit_front_app/src/domain/etc/view/location_map_preview_page.dart';
import 'package:beatit_front_app/src/domain/report/model/report_target_type.dart';
import 'package:beatit_front_app/src/domain/report/util/report_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class PollDetailPage extends ConsumerStatefulWidget {
  const PollDetailPage({
    super.key,
    required this.pollId,
    this.participantCount,
  });

  final int pollId;
  final int? participantCount;

  @override
  ConsumerState<PollDetailPage> createState() => _PollDetailPageState();
}

class _PollDetailPageState extends ConsumerState<PollDetailPage> {
  PollDetailData? _data;
  Map<int, List<PollVoter>> _votersByOption = const {};
  bool _remindBeforeClose = false;
  String? _error;
  final _composerKey = GlobalKey<PostCommentComposerState>();
  final ScrollController _scrollController = ScrollController();

  int get _commentCount => _data?.commentCount ?? 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load({bool isRefresh = false}) async {
    try {
      final result = await ref
          .read(postApiProvider)
          .getPollWithMetadata(widget.pollId);
      if (!mounted) return;
      setState(() {
        _data = result.data;
        _votersByOption = result.votersByOption;
        _remindBeforeClose = result.remindBeforeClose;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      if (isRefresh && _data != null) {
        _showError(error);
      } else {
        setState(() => _error = error.toString());
      }
    }
  }

  void _scrollToLatestComment() {
    // 키보드가 올라와 Scaffold가 리사이즈된 다음 마지막 댓글을 보여줍니다.
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      if (!mounted ||
          !_scrollController.hasClients ||
          _composerKey.currentState?.isReplying == true)
        return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _showError(Object error) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  void _showOptionsPreview() {
    final data = _data;
    if (data == null) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      barrierColor: !isDark
          ? Colors.black54
          : AppColor.gray1.withValues(alpha: 0.54),
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      builder: (sheetContext) => PollOptionsPreviewSheet(
        items: data.pollItems,
        isMusic: data.pollType == 'MUSIC',
        onLocationTap: (locationId) {
          Navigator.of(sheetContext).pop();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => LocationMapPreviewPage(locationId: locationId),
            ),
          );
        },
      ),
    );
  }

  void _showOptionVoters(int index) {
    final data = _data;
    // 익명 투표에서는 백엔드도 투표자 신원을 반환하지 않습니다.
    if (data == null ||
        data.isAnonymous ||
        !data.pollItems.any((item) => item.isVoted) ||
        index < 0 ||
        index >= data.pollItems.length)
      return;
    final optionId = data.pollItems[index].itemId;
    final voters = _votersByOption[optionId] ?? const <PollVoter>[];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      barrierColor: !isDark
          ? Colors.black54
          : AppColor.gray1.withValues(alpha: 0.54),
      backgroundColor: context.colors.surface,
      isScrollControlled: true,
      builder: (_) => PollVotersSheet(
        optionTitle: () {
          final item = data.pollItems[index];
          return item.content?.trim().isNotEmpty == true
              ? item.content!.trim()
              : item.locationName?.trim().isNotEmpty == true
              ? item.locationName!.trim()
              : item.location?.trim().isNotEmpty == true
              ? item.location!.trim()
              : item.title?.trim().isNotEmpty == true
              ? item.title!.trim()
              : '투표 항목';
        }(),
        loadVoters: () async => voters,
      ),
    );
  }

  Future<bool> _addComment(
    String message,
    int? parentId,
    List<int> mentions,
  ) async {
    if (message.trim().isEmpty) return false;
    try {
      await ref
          .read(postApiProvider)
          .commentPoll(
            widget.pollId,
            message.trim(),
            parentCommentId: parentId,
            mentionedUserIds: mentions,
          );
      if (mounted) await _load(isRefresh: true);
      return true;
    } catch (error) {
      _showError(error);
      return false;
    }
  }

  Future<void> _deleteComment(int id) async {
    try {
      await ref.read(postApiProvider).deletePollComment(widget.pollId, id);
      if (mounted) await _load(isRefresh: true);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _openEditPage() async {
    final data = _data;
    if (data == null || !data.isWriter) return;

    final hasVotes =
        (widget.participantCount ?? 0) > 0 ||
        data.pollItems.any((item) => item.voteCount > 0);
    if (hasVotes) {
      _showError('참여자가 있는 투표는 수정할 수 없습니다.');
      return;
    }

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PollCreatePage(
          initialData: data,
          initialRemindBeforeClose: _remindBeforeClose,
        ),
      ),
    );

    if (updated == true && mounted) {
      await _load(isRefresh: true);
    }
  }

  Future<void> _reportPost() async {
    final shouldRefresh = await openReportPage(
      context: context,
      ref: ref,
      targetType: ReportTargetType.poll,
      targetId: widget.pollId,
    );
    if (shouldRefresh && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _reportComment(PostComment comment) async {
    final shouldRefresh = await openReportPage(
      context: context,
      ref: ref,
      targetType: ReportTargetType.postComment,
      targetId: comment.commentId,
    );
    if (shouldRefresh && mounted) await _load(isRefresh: true);
  }

  Future<void> _confirmDelete() async {
    try {
      final confirmed = await AppPopup.show(
        context,
        title: '삭제하시겠습니까?',
        content: '삭제한 내용은 복구할 수 없습니다.',
        buttonNum: ButtonNum.two,
        warningType: WarningType.circle,
        confirmText: '삭제',
        cancelText: '취소',
        confirmTask: () => ref.read(postApiProvider).deletePoll(widget.pollId),
      );
      if (confirmed == true && mounted) Navigator.of(context).pop(true);
    } catch (error) {
      _showError(error);
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return formatPostDateTime(dateTime);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (_data == null) {
      return Scaffold(
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator()
              : Text(_error!),
        ),
      );
    }
    return Scaffold(
      appBar: AppTopAppBar.backMore(
        onBackPressed: () {
          Navigator.of(context).maybePop();
        },
        moreMenuOffset: const Offset(-16, 40),
        moreMenuItems: [
          if (_data!.isWriter) ...[
            AppDropdownItem(label: '수정하기', onPressed: _openEditPage),
            AppDropdownItem(label: '삭제하기', onPressed: _confirmDelete),
          ] else
            AppDropdownItem(
              label: '신고하기',
              svgLink: 'assets/icons/core/report.svg',
              svgAtEnd: true,
              svgSize: 20,
              onPressed: _reportPost,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _load(isRefresh: true),
                color: context.brands.beatOrange1,
                backgroundColor:
                    !isDark
                    ? Colors.white
                    : AppColor.black,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.x16,
                          AppSpacing.x24,
                          AppSpacing.x16,
                          AppSpacing.x16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _data!.title,
                              softWrap: true,
                              style: FontStyles.bold34.copyWith(
                                color: colors.onSurface,
                                letterSpacing: -0.68,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.x20),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _ProfileAvatar(
                                  imageUrl: _data!.writerProfileImageUrl,
                                ),
                                const SizedBox(width: AppSpacing.x8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _data!.writerName,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: FontStyles.semi14.copyWith(
                                          color: context.grays.black,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.x4),
                                      Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: _formatDateTime(
                                                _data!.createdAt.toLocal(),
                                              ),
                                              style: FontStyles.reg12.copyWith(
                                                color: context.grays.gray4,
                                              ),
                                            ),
                                            if (shouldShowUpdatedAt(
                                              _data!.createdAt,
                                              _data!.updatedAt,
                                            ))
                                              TextSpan(
                                                text:
                                                    ' ｜최종수정일 ${_formatDateTime(_data!.updatedAt.toLocal())}',
                                                style: FontStyles.reg12
                                                    .copyWith(
                                                      color:
                                                          context.grays.gray5,
                                                    ),
                                              ),
                                          ],
                                        ),
                                        softWrap: true,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.x24),
                            SizedBox(
                              width: double.infinity,
                              child: Text(
                                _data!.content ?? '',
                                softWrap: true,
                                style: FontStyles.reg14.copyWith(
                                  color: context.grays.black,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.x24),
                            PollSelectionBox(
                              key: ValueKey(
                                '${_data!.pollId}-${_data!.updatedAt}',
                              ),
                              options: _data!.pollItems
                                  .map(
                                    (item) =>
                                        item.content ??
                                        item.locationName ??
                                        item.location ??
                                        ((item.title ?? '') +
                                            (item.artist == null
                                                ? ''
                                                : ' - ${item.artist}')),
                                  )
                                  .toList(),
                              status:
                                  _data!.closeAt != null &&
                                      !_data!.closeAt!.isAfter(DateTime.now())
                                  ? PollStatus.completed
                                  : PollStatus.inProgress,
                              isAnonymous: _data!.isAnonymous,
                              participantCount: _data!.isAnonymous
                                  ? (widget.participantCount ?? 0)
                                  : _votersByOption.values
                                        .expand(
                                          (voters) => voters.map(
                                            (voter) => voter.userId,
                                          ),
                                        )
                                        .toSet()
                                        .length,
                              selectionMode: _data!.allowMultipleChoice
                                  ? PollSelectionMode.multiple
                                  : PollSelectionMode.single,
                              initialVoteCounts: _data!.pollItems
                                  .map((item) => item.voteCount)
                                  .toList(),
                              initialSelectedIndexes: {
                                for (
                                  var index = 0;
                                  index < _data!.pollItems.length;
                                  index++
                                )
                                  if (_data!.pollItems[index].isVoted) index,
                              },
                              initialHasVoted: _data!.pollItems.any(
                                (item) => item.isVoted,
                              ),
                              optionType: switch (_data!.pollType) {
                                'MUSIC' => PollOptionDisplayType.music,
                                'LOCATION' => PollOptionDisplayType.location,
                                _ => PollOptionDisplayType.text,
                              },
                              onPreviewTap:
                                  _data!.pollType == 'MUSIC' ||
                                      _data!.pollType == 'LOCATION'
                                  ? _showOptionsPreview
                                  : null,
                              onVoteSubmitted: (indexes) async {
                                try {
                                  final api = ref.read(postApiProvider);
                                  if (indexes.isEmpty) {
                                    await api.cancelVote(widget.pollId);
                                  } else {
                                    await api.votePoll(
                                      widget.pollId,
                                      indexes
                                          .map(
                                            (index) =>
                                                _data!.pollItems[index].itemId,
                                          )
                                          .toList(),
                                    );
                                  }
                                  if (mounted) await _load(isRefresh: true);
                                  return true;
                                } catch (error) {
                                  _showError(error);
                                  return false;
                                }
                              },
                              onParticipantTap: _showOptionVoters,
                              onMapTap: (index) {
                                final locationId =
                                    _data!.pollItems[index].locationId;
                                if (locationId != null) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => LocationMapPreviewPage(
                                        locationId: locationId,
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: context.grays.gray7,
                      ),
                      const SizedBox(height: AppSpacing.x16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x16,
                        ),
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.x4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SvgPicture.asset(
                                'assets/icons/post/chat_off.svg',
                                colorFilter: ColorFilter.mode(
                                  context.grays.gray4,
                                  BlendMode.srcIn,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.x4),
                              Text(
                                '댓글 $_commentCount',
                                style: FontStyles.reg14.copyWith(
                                  color: context.grays.gray4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x20),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.x16,
                          0,
                          AppSpacing.x16,
                          AppSpacing.x24,
                        ),
                        child: PostCommentList(
                          comments: _data!.commentList,
                          onReply: (comment) =>
                              _composerKey.currentState?.replyTo(comment),
                          onDelete: _deleteComment,
                          onReport: _reportComment,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ColoredBox(
              color: colors.surface,
              child: PostCommentComposer(
                key: _composerKey,
                onSend: _addComment,
                onFocusForNewComment: _scrollToLatestComment,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({this.imageUrl});

  static const String _fallbackAsset = 'assets/images/auth/profile_orange.png';

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasImageUrl = imageUrl?.trim().isNotEmpty == true;

    return SizedBox(
      width: 40,
      height: 40,
      child: ClipOval(
        child: hasImageUrl
            ? Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) {
                    return child;
                  }

                  return ColoredBox(
                    color: colors.surfaceContainerHighest,
                    child: const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Image.asset(_fallbackAsset, fit: BoxFit.cover);
                },
              )
            : Image.asset(_fallbackAsset, fit: BoxFit.cover),
      ),
    );
  }
}
