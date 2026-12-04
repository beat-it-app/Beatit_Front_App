import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/domain/post/widget/poll_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum PollStatus { inProgress, completed }

enum PollOptionDisplayType { text, music, location }

enum PollSelectionMode {
  /// 조건 문구는 표시하지 않되, 선택 동작은 단일 선택으로 처리합니다.
  unspecified,
  single,
  multiple,
}

class PollSelectionBox extends StatefulWidget {
  const PollSelectionBox({
    super.key,
    this.hintText = '댓글을 입력해주세요.',
    this.sendButtonSemanticLabel = '메시지 보내기',
    this.enabled = true,
    this.options = const ['선택지 1', '선택지 2', '선택지 3'],
    this.status = PollStatus.inProgress,
    this.participantCount = 0,
    this.isAnonymous = true,
    this.selectionMode = PollSelectionMode.single,
    this.initialVoteCounts = const [],
    this.initialSelectedIndexes = const <int>{},
    this.initialHasVoted = false,
    this.onVoteSubmitted,
    this.onMapTap,
    this.optionType = PollOptionDisplayType.text,
    this.onPreviewTap,
    this.onParticipantTap,
  });

  /// 기존 호출부 호환을 위해 유지합니다.
  final String hintText;

  /// 기존 호출부 호환을 위해 유지합니다.
  final String sendButtonSemanticLabel;

  final bool enabled;
  final List<String> options;

  /// 진행 중 / 종료 상태입니다.
  final PollStatus status;

  /// 현재 투표에 참여한 사람 수입니다.
  final int participantCount;

  /// true일 때만 상단 조건에 `익명 투표`를 표시합니다.
  final bool isAnonymous;

  /// single: 복수 선택 불가 / multiple: 복수 선택 가능 / unspecified: 문구 미표시
  final PollSelectionMode selectionMode;

  /// 각 선택지의 서버 기준 득표 수입니다. options 길이보다 짧으면 나머지는 0으로 처리합니다.
  final List<int> initialVoteCounts;

  /// 현재 사용자가 선택해 둔 선택지 index입니다.
  final Set<int> initialSelectedIndexes;

  /// 현재 사용자가 이미 투표를 완료한 상태인지 여부입니다.
  final bool initialHasVoted;

  /// 실제 API 연결 지점입니다. 현재 선택된 option index들을 전달합니다.
  /// 이미 투표한 사용자가 모든 선택지를 해제하면 빈 Set을 전달해 취소를 요청합니다.
  final Future<bool> Function(Set<int>)? onVoteSubmitted;

  /// `지도보기`를 눌렀을 때 option index를 전달합니다.
  final ValueChanged<int>? onMapTap;
  final PollOptionDisplayType optionType;
  final VoidCallback? onPreviewTap;

  /// 결과 화면의 인원수 widget을 눌렀을 때 option index를 전달합니다.
  final ValueChanged<int>? onParticipantTap;

  @override
  State<PollSelectionBox> createState() => _PollSelectionBoxState();
}

class _PollSelectionBoxState extends State<PollSelectionBox> {
  late Set<int> _selectedIndexes;
  late Set<int> _submittedIndexes;
  late List<int> _voteCounts;
  late int _participantCount;
  late bool _hasVoted;
  late bool _showResults;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _syncAllFromWidget();
  }

  @override
  void didUpdateWidget(covariant PollSelectionBox oldWidget) {
    super.didUpdateWidget(oldWidget);

    final optionsChanged = !listEquals(oldWidget.options, widget.options);
    final voteCountsChanged = !listEquals(
      oldWidget.initialVoteCounts,
      widget.initialVoteCounts,
    );
    final selectedIndexesChanged = !setEquals(
      oldWidget.initialSelectedIndexes,
      widget.initialSelectedIndexes,
    );
    final voteStateChanged =
        oldWidget.initialHasVoted != widget.initialHasVoted;

    if (optionsChanged) {
      _syncAllFromWidget();
      return;
    }

    if (voteCountsChanged) {
      _voteCounts = _normalizedVoteCounts();
    }

    if (oldWidget.participantCount != widget.participantCount) {
      _participantCount = _normalizedParticipantCount(widget.participantCount);
    }

    if (selectedIndexesChanged || voteStateChanged) {
      _selectedIndexes = _normalizedSelectedIndexes(
        widget.initialSelectedIndexes,
      );
      _hasVoted = widget.initialHasVoted;
      _submittedIndexes = _hasVoted ? Set<int>.from(_selectedIndexes) : <int>{};
      _showResults = widget.status == PollStatus.completed || _hasVoted;
    }

    if (oldWidget.status != widget.status) {
      _showResults = widget.status == PollStatus.completed || _hasVoted;
    }
  }

  void _syncAllFromWidget() {
    _selectedIndexes = _normalizedSelectedIndexes(
      widget.initialSelectedIndexes,
    );
    _hasVoted = widget.initialHasVoted;
    _submittedIndexes = _hasVoted ? Set<int>.from(_selectedIndexes) : <int>{};
    _voteCounts = _normalizedVoteCounts();
    _participantCount = _normalizedParticipantCount(widget.participantCount);
    _showResults = widget.status == PollStatus.completed || _hasVoted;
  }

  Set<int> _normalizedSelectedIndexes(Set<int> indexes) {
    return indexes
        .where((index) => index >= 0 && index < widget.options.length)
        .toSet();
  }

  List<int> _normalizedVoteCounts() {
    return List<int>.generate(widget.options.length, (index) {
      if (index >= widget.initialVoteCounts.length) {
        return 0;
      }

      final count = widget.initialVoteCounts[index];
      return count < 0 ? 0 : count;
    });
  }

  int _normalizedParticipantCount(int count) => count < 0 ? 0 : count;

  bool get _canEditVote {
    return widget.enabled &&
        widget.status == PollStatus.inProgress &&
        !_showResults;
  }

  int get _maxVoteCount {
    var maxCount = 0;

    for (final count in _voteCounts) {
      if (count > maxCount) {
        maxCount = count;
      }
    }

    return maxCount;
  }

  String get _statusText {
    switch (widget.status) {
      case PollStatus.inProgress:
        return '진행 중인 투표';
      case PollStatus.completed:
        return '종료한 투표';
    }
  }

  List<String> get _pollMetaTexts {
    final texts = <String>[if (_hasVoted) '$_participantCount명 참여'];

    if (widget.isAnonymous) {
      texts.add('익명 투표');
    }

    switch (widget.selectionMode) {
      case PollSelectionMode.unspecified:
        break;
      case PollSelectionMode.single:
        texts.add('복수 선택 불가');
        break;
      case PollSelectionMode.multiple:
        texts.add('복수 선택 가능');
        break;
    }

    return texts;
  }

  void _toggleOption(int index) {
    if (!_canEditVote) {
      return;
    }

    setState(() {
      final isSelected = _selectedIndexes.contains(index);

      if (widget.selectionMode == PollSelectionMode.multiple) {
        if (isSelected) {
          _selectedIndexes.remove(index);
        } else {
          _selectedIndexes.add(index);
        }
        return;
      }

      if (isSelected) {
        _selectedIndexes.clear();
        return;
      }

      _selectedIndexes
        ..clear()
        ..add(index);
    });
  }

  Future<void> _submitVote() async {
    if (!widget.enabled ||
        widget.status != PollStatus.inProgress ||
        (_selectedIndexes.isEmpty && !_hasVoted) ||
        _submitting ||
        widget.onVoteSubmitted == null) {
      return;
    }

    final submittedIndexes = Set<int>.from(_selectedIndexes);
    final hadVoted = _hasVoted;
    final isCancel = hadVoted && submittedIndexes.isEmpty;
    setState(() => _submitting = true);
    try {
      final succeeded = await widget.onVoteSubmitted!(
        Set<int>.unmodifiable(submittedIndexes),
      );
      if (!mounted || !succeeded) return;
      setState(() {
        if (!hadVoted) _participantCount += 1;
        if (isCancel && _participantCount > 0) _participantCount -= 1;
        _submittedIndexes = submittedIndexes;
        _hasVoted = !isCancel;
        _showResults = !isCancel;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _startRevote() {
    if (!widget.enabled ||
        widget.status != PollStatus.inProgress ||
        !_hasVoted) {
      return;
    }

    setState(() {
      _selectedIndexes = Set<int>.from(_submittedIndexes);
      _showResults = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final inputTheme = theme.inputDecorationTheme;
    final isDark = theme.brightness == Brightness.dark;

    final inputBackgroundColor =
        inputTheme.fillColor ?? colors.surfaceContainerHighest;
    final isCompleted = widget.status == PollStatus.completed;
    final statusColor = isCompleted
        ? context.grays.gray4
        : context.brands.beatOrange2;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x16,
            vertical: AppSpacing.x16,
          ),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(
              color: !isDark ? AppColor.gray7 : AppColor.gray3,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Wrap(
                    spacing: AppSpacing.x8,
                    runSpacing: AppSpacing.x4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/check/check.svg',
                          colorFilter: ColorFilter.mode(
                            AppColor.white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                      Text(
                        _statusText,
                        style: FontStyles.bold14.copyWith(color: statusColor),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: AppSpacing.x4,
                    runSpacing: AppSpacing.x4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (var i = 0; i < _pollMetaTexts.length; i++) ...[
                        Text(
                          _pollMetaTexts[i],
                          style: FontStyles.med12.copyWith(
                            color: context.grays.gray5,
                          ),
                        ),
                        if (i != _pollMetaTexts.length - 1)
                          Text(
                            '•',
                            style: FontStyles.med12.copyWith(
                              color: context.grays.gray5,
                            ),
                          ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.x16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < widget.options.length; i++) ...[
                    _PollOptionButton(
                      text: widget.options[i],
                      isSelected: _selectedIndexes.contains(i),
                      enabled: _canEditVote,
                      backgroundColor: inputBackgroundColor,
                      onPressed: () => _toggleOption(i),
                      trailing: _hasVoted
                          ? _PollNumWidget(
                              text: '${_voteCounts[i]}명',
                              onTap:
                                  widget.onParticipantTap != null &&
                                      !widget.isAnonymous
                                  ? () => widget.onParticipantTap?.call(i)
                                  : null,
                              color:
                                  _maxVoteCount > 0 &&
                                      _voteCounts[i] == _maxVoteCount
                                  ? colors.primary
                                  // 다크 모드의 선택된 항목은 배경이 밝아 어두운 색을 씁니다.
                                  : !isDark || !_selectedIndexes.contains(i)
                                  ? context.grays.black
                                  : AppColor.gray1,
                            )
                          : widget.optionType == PollOptionDisplayType.text
                          ? const SizedBox.shrink()
                          : SvgPicture.asset(
                              widget.optionType == PollOptionDisplayType.music
                                  ? 'assets/icons/post/music_symbol.svg'
                                  : 'assets/icons/post/gps.svg',
                              width: 24,
                              height: 24,
                              colorFilter: ColorFilter.mode(
                                context.brands.beatOrange1,
                                BlendMode.srcIn,
                              ),
                            ),
                    ),
                    const SizedBox(height: AppSpacing.x8),
                  ],
                  if (widget.status == PollStatus.inProgress)
                    PollButton(
                      text: _showResults
                          ? '다시 투표하기'
                          : _hasVoted && _selectedIndexes.isEmpty
                          ? '투표 취소하기'
                          : '투표하기',
                      enabled:
                          !_submitting &&
                          (_showResults ||
                              _hasVoted ||
                              _selectedIndexes.isNotEmpty),
                      onPressed: _showResults ? _startRevote : _submitVote,
                    )
                  else
                    PollButton(text: '투표 마감', enabled: false, onPressed: () {}),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x12),

        if (widget.onPreviewTap != null) ...[
          Container(
            height: 28.0,
            alignment: Alignment.centerRight,
            child: _TextLinkButton(
              text: widget.optionType == PollOptionDisplayType.music
                  ? '음악 미리듣기'
                  : '장소 미리보기',
              iconLink: widget.optionType == PollOptionDisplayType.music
                  ? 'assets/icons/post/play.svg'
                  : 'assets/icons/etc/search.svg',
              iconSize: widget.optionType == PollOptionDisplayType.music
                  ? 8.0
                  : 11.0,
              onTap: widget.onPreviewTap!,
              color: context.brands.beatOrange1,
            ),
          ),
        ] else ...[
          SizedBox(height: 28.0),
        ],
      ],
    );
  }
}

class _PollOptionButton extends StatelessWidget {
  const _PollOptionButton({
    required this.text,
    required this.isSelected,
    required this.enabled,
    required this.backgroundColor,
    required this.onPressed,
    required this.trailing,
  });

  final String text;
  final bool isSelected;
  final bool enabled;
  final Color backgroundColor;
  final VoidCallback onPressed;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final optionBackgroundColor = isSelected
        ? context.brands.beatOrange6
        : backgroundColor;
    final optionBorderColor = isSelected
        ? context.brands.beatOrange2
        : Colors.transparent;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(AppRadius.md),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Ink(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x12,
              vertical: AppSpacing.x12,
            ),
            decoration: BoxDecoration(
              color: optionBackgroundColor,
              border: Border.all(color: optionBorderColor, width: 1),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.primary
                              : !isDark
                              ? AppColor.white
                              : AppColor.gray6,
                          border: Border.all(
                            color: isSelected
                                ? Colors.transparent
                                : context.grays.gray6,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: isSelected
                            ? SvgPicture.asset(
                                'assets/icons/check/check.svg',
                                colorFilter: ColorFilter.mode(
                                  AppColor.white,
                                  BlendMode.srcIn,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: AppSpacing.x8),
                      Expanded(
                        child: Text(
                          text,
                          softWrap: true,
                          style: isSelected
                              ? FontStyles.med14.copyWith(
                                  color: context.brands.beatOrange1,
                                )
                              : FontStyles.reg14.copyWith(
                                  color: context.grays.black,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.x8),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TextLinkButton extends StatelessWidget {
  const _TextLinkButton({
    required this.text,
    required this.iconLink,
    required this.iconSize,
    required this.onTap,
    required this.color,
  });

  final String text;
  final String iconLink;
  final double iconSize;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                padding: const EdgeInsets.only(left: 1.0),
                child: Center(
                  child: SvgPicture.asset(
                    iconLink,
                    width: iconSize,
                    height: iconSize,
                    colorFilter: ColorFilter.mode(
                      AppColor.white,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                text,
                style: FontStyles.semi14.copyWith(
                  color: !isDark ? AppColor.gray1 : AppColor.gray6,
                  decorationThickness: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PollNumWidget extends StatelessWidget {
  const _PollNumWidget({
    required this.text,
    required this.onTap,
    required this.color,
  });

  final String text;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/icons/post/people.svg',
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
              const SizedBox(width: AppSpacing.x4),
              Text(text, style: FontStyles.reg14.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
