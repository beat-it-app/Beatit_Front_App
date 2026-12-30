import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/utils/app_date_time_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/domain/etc/model/team_member_search_result.dart';
import 'package:beatit_front_app/src/domain/etc/provider/member_selection_provider.dart';
import 'package:beatit_front_app/src/domain/etc/widget/member_selection_item.dart';
import 'package:beatit_front_app/src/domain/post/widget/app_comment_input.dart';
import 'package:beatit_front_app/src/domain/team/model/team_archive_detail_model.dart';

class TeamArchiveCommentList extends StatelessWidget {
  const TeamArchiveCommentList({
    super.key,
    required this.comments,
    required this.canModerate,
    required this.onReply,
    required this.onDelete,
    this.onReport,
  });

  final List<TeamArchiveCommentModel> comments;
  final bool canModerate;
  final ValueChanged<TeamArchiveCommentModel> onReply;
  final Future<void> Function(int commentId) onDelete;
  final ValueChanged<TeamArchiveCommentModel>? onReport;

  @override
  Widget build(BuildContext context) {
    if (comments.isEmpty) {
      return const SizedBox(width: double.infinity, height: 150);
    }

    return Column(
      children: [
        for (final comment in comments) ...[
          _ArchiveSwipeComment(
            key: ValueKey(comment.commentId),
            comment: comment,
            canDelete: canModerate || comment.isMine,
            onReply: () => onReply(comment),
            onReport: onReport == null || comment.isMine
                ? null
                : () => onReport!(comment),
            replyToName: null,
            onDelete: () => onDelete(comment.commentId),
          ),
          for (final reply in comment.replies)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.x20,
                top: AppSpacing.x12,
              ),
              child: _ArchiveSwipeComment(
                key: ValueKey(reply.commentId),
                comment: reply,
                canDelete: canModerate || reply.isMine,
                onReply: () => onReply(reply),
                onReport: onReport == null || reply.isMine
                    ? null
                    : () => onReport!(reply),
                replyToName: comment.writerName,
                onDelete: () => onDelete(reply.commentId),
              ),
            ),
          const SizedBox(height: AppSpacing.x20),
        ],
      ],
    );
  }
}

class _ArchiveSwipeComment extends StatefulWidget {
  const _ArchiveSwipeComment({
    super.key,
    required this.comment,
    required this.canDelete,
    required this.onReply,
    required this.onDelete,
    required this.replyToName,
    this.onReport,
  });

  final TeamArchiveCommentModel comment;
  final String? replyToName;
  final bool canDelete;
  final VoidCallback onReply;
  final Future<void> Function() onDelete;
  final VoidCallback? onReport;

  @override
  State<_ArchiveSwipeComment> createState() => _ArchiveSwipeCommentState();
}

class _ArchiveSwipeCommentState extends State<_ArchiveSwipeComment> {
  static const double _actionWidth = 80;

  bool _opened = false;
  bool _deleting = false;
  double _dragDistance = 0;

  double get _actionsWidth =>
      (widget.canDelete ? _actionWidth : 0) +
      (widget.onReport != null ? _actionWidth : 0);

  void _report() {
    setState(() => _opened = false);
    widget.onReport?.call();
  }

  Future<void> _delete() async {
    if (_deleting) return;

    setState(() => _deleting = true);
    try {
      await widget.onDelete();
    } finally {
      if (mounted) {
        setState(() {
          _deleting = false;
          _opened = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    final colors = Theme.of(context).colorScheme;

    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.onReport != null)
                  _SwipeAction(
                    width: _actionWidth,
                    color: context.grays.gray1,
                    icon: 'assets/icons/core/report.svg',
                    iconSize: 20,
                    label: '댓글 신고',
                    onTap: _report,
                  ),
                if (widget.canDelete)
                  _SwipeAction(
                    width: _actionWidth,
                    color: context.brands.beatOrange1,
                    icon: 'assets/icons/post/waste.svg',
                    label: '댓글 삭제',
                    isLoading: _deleting,
                    onTap: _delete,
                  ),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.deferToChild,
            onHorizontalDragStart: (_) => _dragDistance = 0,
            onHorizontalDragUpdate: (details) {
              _dragDistance += details.delta.dx;
            },
            onHorizontalDragEnd: (_) {
              if (_actionsWidth == 0 || _deleting) return;

              if (_dragDistance < -48) {
                if (!_opened) setState(() => _opened = true);
                return;
              }

              if (_dragDistance > 32 && _opened) {
                setState(() => _opened = false);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              transform: Matrix4.translationValues(
                _opened ? -_actionsWidth : 0,
                0,
                0,
              ),
              color: colors.surface,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: ClipOval(
                      child: comment.profileImageUrl?.trim().isNotEmpty == true
                          ? Image.network(
                              comment.profileImageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Image.asset(
                                  'assets/images/auth/profile_orange.png',
                                  fit: BoxFit.cover,
                                );
                              },
                            )
                          : Image.asset(
                              'assets/images/auth/profile_orange.png',
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          comment.writerName,
                          style: FontStyles.semi14.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          _formatDate(comment.createdAt),
                          style: FontStyles.reg12.copyWith(
                            color: context.grays.gray4,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x8),
                        Text.rich(
                          _commentContent(
                            context,
                            comment.content,
                            comment.mentionedUsers,
                            widget.replyToName,
                          ),
                          softWrap: true,
                        ),
                        const SizedBox(height: AppSpacing.x4),
                        TextButton(
                          onPressed: widget.onReply,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            minimumSize: Size.zero,
                          ),
                          child: Text(
                            '답글',
                            style: FontStyles.med12.copyWith(
                              color: context.grays.gray4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDate(String rawDate) {
    if (rawDate.isEmpty) return '';
    try {
      return AppDateTimeFormatter.formatDateTime(DateTime.parse(rawDate));
    } catch (_) {
      return rawDate;
    }
  }

  static final RegExp _replyTargetPattern = RegExp(r'^↳([^↳\n]{1,80})↳\s*');
  static final RegExp _legacyMentionPattern = RegExp(
    r'@\{([^}]+)\}|@([a-zA-Z0-9가-힣_]+)',
  );

  static TextSpan _commentContent(
    BuildContext context,
    String content,
    List<ArchiveMentionUserModel> mentionedUsers,
    String? fallbackReplyToName,
  ) {
    final replyMatch = fallbackReplyToName == null
        ? null
        : _replyTargetPattern.firstMatch(content);
    final replyName = replyMatch?.group(1)?.trim() ?? fallbackReplyToName;
    final body = replyMatch == null
        ? content
        : content.substring(replyMatch.end);
    final bodySpan = _mentionText(context, body, mentionedUsers);
    if (replyName == null || replyName.isEmpty) return bodySpan;

    return TextSpan(
      style: FontStyles.reg14.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.x4),
            child: SvgPicture.asset(
              'assets/icons/core/enter.svg',
              width: 14,
              height: 14,
              colorFilter: ColorFilter.mode(
                Theme.of(context).colorScheme.onSurface,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
        TextSpan(
          text: replyName,
          style: FontStyles.semi14.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const TextSpan(text: ' '),
        bodySpan,
      ],
    );
  }

  static TextSpan _mentionText(
    BuildContext context,
    String content,
    List<ArchiveMentionUserModel> mentionedUsers,
  ) {
    final explicitNames = <String>{};
    final visibleText = content.replaceAllMapped(_legacyMentionPattern, (
      match,
    ) {
      final name = match.group(1) ?? match.group(2) ?? '';
      if (name.isNotEmpty) explicitNames.add(name);
      return name;
    });

    final names =
        <String>{
            ...mentionedUsers.map((item) => item.nickname.trim()),
            ...explicitNames,
          }.where((value) => value.isNotEmpty).toList()
          ..sort((a, b) => b.length.compareTo(a.length));

    final baseStyle = FontStyles.reg14.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    );
    if (names.isEmpty) return TextSpan(text: visibleText, style: baseStyle);

    final tokenPattern = RegExp(names.map(RegExp.escape).join('|'));
    final spans = <TextSpan>[];
    var cursor = 0;

    for (final match in tokenPattern.allMatches(visibleText)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: visibleText.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: FontStyles.semi14.copyWith(color: context.brands.beatOrange1),
        ),
      );
      cursor = match.end;
    }

    if (cursor < visibleText.length) {
      spans.add(TextSpan(text: visibleText.substring(cursor)));
    }
    return TextSpan(style: baseStyle, children: spans);
  }
}

class _SwipeAction extends StatelessWidget {
  const _SwipeAction({
    required this.width,
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconSize = 24,
    this.isLoading = false,
  });

  final double width;
  final Color color;
  final String icon;
  final double iconSize;
  final String label;
  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          color: color,
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : SvgPicture.asset(
                      icon,
                      width: iconSize,
                      height: iconSize,
                      colorFilter: const ColorFilter.mode(
                        AppColor.white,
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

typedef SendArchiveComment =
    Future<bool> Function(
      String content,
      int? parentCommentId,
      List<int> mentionedUserIds,
    );

class TeamArchiveCommentComposer extends ConsumerStatefulWidget {
  const TeamArchiveCommentComposer({super.key, required this.onSend});

  final SendArchiveComment onSend;

  @override
  ConsumerState<TeamArchiveCommentComposer> createState() =>
      TeamArchiveCommentComposerState();
}

class TeamArchiveCommentComposerState
    extends ConsumerState<TeamArchiveCommentComposer> {
  final _controller = _MentionCommentController();
  final _focusNode = FocusNode();
  final _selectedMembers = <TeamMemberSearchResult>[];

  int? _parentId;
  String? _replyName;
  bool _sending = false;
  int? _mentionStart;
  String? _mentionQuery;

  void replyTo(TeamArchiveCommentModel comment) {
    setState(() {
      _parentId = comment.commentId;
      _replyName = comment.writerName;
    });
    _focusNode.requestFocus();
  }

  void _handleInputChanged(String value) {
    final selection = _controller.selection;
    final cursor = selection.baseOffset >= 0
        ? selection.baseOffset
        : value.length;
    if (cursor < 0 || cursor > value.length) {
      _hideMentionSuggestions();
      return;
    }

    final beforeCursor = value.substring(0, cursor);
    final atIndex = beforeCursor.lastIndexOf('@');
    if (atIndex < 0) {
      _hideMentionSuggestions();
      return;
    }

    if (atIndex > 0 && !RegExp(r'\s').hasMatch(beforeCursor[atIndex - 1])) {
      _hideMentionSuggestions();
      return;
    }

    final query = beforeCursor.substring(atIndex + 1);
    if (query.contains(RegExp(r'[\s{}]'))) {
      _hideMentionSuggestions();
      return;
    }

    setState(() {
      _mentionStart = atIndex;
      _mentionQuery = query;
    });

    final memberState = ref.read(memberSelectionProvider);
    if (!memberState.isLoading && memberState.members.isEmpty) {
      ref.read(memberSelectionProvider.notifier).loadMembers();
    }
  }

  void _hideMentionSuggestions() {
    if (_mentionQuery == null && _mentionStart == null) return;

    setState(() {
      _mentionStart = null;
      _mentionQuery = null;
    });
  }

  List<TeamMemberSearchResult> _visibleMentionMembers(
    MemberSelectionState state,
  ) {
    final query = (_mentionQuery ?? '').trim().toLowerCase();
    final members = query.isEmpty
        ? state.members
        : state.members.where(
            (member) => member.userName.toLowerCase().contains(query),
          );

    return members.take(5).toList(growable: false);
  }

  void _selectMention(TeamMemberSearchResult member) {
    final start = _mentionStart;
    final cursor = _controller.selection.baseOffset >= 0
        ? _controller.selection.baseOffset
        : _controller.text.length;

    if (start == null || cursor < start || cursor > _controller.text.length) {
      return;
    }

    final visibleMention = '${member.userName} ';
    final updated = _controller.text.replaceRange(
      start,
      cursor,
      visibleMention,
    );
    final nextCursor = start + visibleMention.length;

    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: nextCursor),
    );

    if (!_selectedMembers.any(
      (selected) => selected.userPublicId == member.userPublicId,
    )) {
      _selectedMembers.add(member);
    }
    _syncMentionTextStyle();

    setState(() {
      _mentionStart = null;
      _mentionQuery = null;
    });
    _focusNode.requestFocus();
  }

  void _syncMentionTextStyle() {
    _controller.setMentionNames(
      _selectedMembers.map((member) => member.userName),
    );
  }

  Future<void> _send(String content) async {
    if (_sending) return;

    final ids = _selectedMembers
        .where((member) => member.userId != null)
        .where((member) => content.contains(member.userName.trim()))
        .map((member) => member.userId!)
        .toSet()
        .toList();

    setState(() => _sending = true);
    try {
      final payload = _parentId == null || _replyName == null
          ? content
          : '↳${_replyName!}↳ $content';
      final sent = await widget.onSend(payload, _parentId, ids);
      if (sent && mounted) {
        setState(() {
          _controller.clear();
          _selectedMembers.clear();
          _controller.setMentionNames(const <String>[]);
          _parentId = null;
          _replyName = null;
          _mentionStart = null;
          _mentionQuery = null;
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _cancelReply() {
    setState(() {
      _parentId = null;
      _replyName = null;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memberState = ref.watch(memberSelectionProvider);
    final mentionMembers = _visibleMentionMembers(memberState);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_mentionQuery != null)
          _MentionSuggestionList(
            state: memberState,
            members: mentionMembers,
            onSelected: _selectMention,
          ),
        if (_replyName != null)
          _ReplyTargetBar(replyName: _replyName!, onClose: _cancelReply),
        AppCommentInput(
          controller: _controller,
          focusNode: _focusNode,
          enabled: !_sending,
          onChanged: _handleInputChanged,
          onSend: _send,
        ),
      ],
    );
  }
}

class _MentionSuggestionList extends StatelessWidget {
  const _MentionSuggestionList({
    required this.state,
    required this.members,
    required this.onSelected,
  });

  final MemberSelectionState state;
  final List<TeamMemberSearchResult> members;
  final ValueChanged<TeamMemberSearchResult> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 240),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: context.grays.gray7)),
      ),
      child: state.isLoading
          ? const SizedBox(
              height: 56,
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          : state.errorMessage != null
          ? const SizedBox.shrink()
          : members.isEmpty
          ? SizedBox(
              height: 56,
              child: Center(
                child: Text(
                  '검색된 멤버가 없습니다.',
                  style: FontStyles.med14.copyWith(color: context.grays.gray5),
                ),
              ),
            )
          : ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: members.length,
              itemBuilder: (context, index) {
                final member = members[index];
                return MemberSelectionItem(
                  name: member.userName,
                  role: MemberSelectionRole.fromApiValue(member.teamRole),
                  profileImageUrl: member.profileImageUrl,
                  isSelected: false,
                  onTap: () => onSelected(member),
                );
              },
            ),
    );
  }
}

class _ReplyTargetBar extends StatelessWidget {
  const _ReplyTargetBar({required this.replyName, required this.onClose});

  final String replyName;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(
        left: AppSpacing.x16,
        right: AppSpacing.x8,
        top: AppSpacing.x8,
        bottom: AppSpacing.x4,
      ),
      decoration: BoxDecoration(
        color: context.grays.white,
        border: Border(top: BorderSide(color: context.grays.gray5)),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/core/enter.svg',
            colorFilter: ColorFilter.mode(context.grays.gray1, BlendMode.srcIn),
          ),
          const SizedBox(width: AppSpacing.x8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: FontStyles.med14.copyWith(color: context.grays.gray4),
                children: [
                  TextSpan(
                    text: replyName,
                    style: FontStyles.med14.copyWith(
                      color: context.brands.beatOrange1,
                    ),
                  ),
                  const TextSpan(text: ' 님에게 답글 작성 중'),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Semantics(
            button: true,
            label: '답글 작성 취소',
            child: IconButton(
              onPressed: onClose,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.close_rounded,
                size: 18,
                color: context.grays.gray4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MentionCommentController extends TextEditingController {
  List<String> _mentionNames = const <String>[];

  void setMentionNames(Iterable<String> names) {
    final nextNames =
        names
            .map((name) => name.trim())
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length));

    _mentionNames = nextNames;
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (_mentionNames.isEmpty || text.isEmpty) {
      return TextSpan(style: style, text: text);
    }

    final pattern = RegExp(_mentionNames.map(RegExp.escape).join('|'));
    final spans = <TextSpan>[];
    var cursor = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }

      spans.add(
        TextSpan(
          text: match.group(0),
          style:
              style?.copyWith(color: context.brands.beatOrange1) ??
              TextStyle(color: context.brands.beatOrange1),
        ),
      );
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return TextSpan(style: style, children: spans);
  }
}
