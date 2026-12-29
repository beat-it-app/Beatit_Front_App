import 'package:beatit_front_app/src/core/network/block_api.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/utils/app_date_time_formatter.dart';
import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/widgets/appbars/app_top_appbar.dart';
import 'package:beatit_front_app/src/core/widgets/bottomsheets/app_time_bottomsheet.dart';
import 'package:beatit_front_app/src/core/widgets/buttons/app_add_button.dart';
import 'package:beatit_front_app/src/core/widgets/buttons/app_button.dart';
import 'package:beatit_front_app/src/core/widgets/inputs/app_field_message.dart';
import 'package:beatit_front_app/src/core/widgets/inputs/app_text_area.dart';
import 'package:beatit_front_app/src/core/widgets/inputs/app_text_field.dart';
import 'package:beatit_front_app/src/core/widgets/popups/app_popup.dart';
import 'package:beatit_front_app/src/domain/cal/model/schedule/schedule_create_request.dart';
import 'package:beatit_front_app/src/domain/cal/model/schedule/schedule_detail_response.dart';
import 'package:beatit_front_app/src/domain/cal/model/schedule/schedule_update_request.dart';
import 'package:beatit_front_app/src/domain/cal/provider/cal_mutation_provider.dart';
import 'package:beatit_front_app/src/domain/cal/provider/cal_schedule_music_cache_provider.dart';
import 'package:beatit_front_app/src/domain/cal/view/schedule_file_preview_page.dart';
import 'package:beatit_front_app/src/domain/cal/widget/add_member_button.dart';
import 'package:beatit_front_app/src/domain/etc/model/location_search_result.dart';
import 'package:beatit_front_app/src/domain/etc/model/music_search_result.dart';
import 'package:beatit_front_app/src/domain/etc/model/team_member_search_result.dart';
import 'package:beatit_front_app/src/domain/etc/provider/location_detail_provider.dart';
import 'package:beatit_front_app/src/domain/etc/provider/member_selection_provider.dart';
import 'package:beatit_front_app/src/domain/etc/view/location_search_page.dart';
import 'package:beatit_front_app/src/domain/etc/view/member_selection_page.dart';
import 'package:beatit_front_app/src/domain/etc/view/music_search_page.dart';
import 'package:beatit_front_app/src/domain/etc/widget/member_selection_item.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CalCreatePage extends ConsumerStatefulWidget {
  const CalCreatePage({super.key, this.initialSchedule, this.initialDate});

  /// 값이 있으면 동일한 화면을 일정 수정 화면으로 사용한다.
  final ScheduleDetailData? initialSchedule;

  /// 캘린더에서 선택한 날짜. 수정 모드에서는 기존 일정의 날짜가 우선합니다.
  final DateTime? initialDate;

  @override
  ConsumerState<CalCreatePage> createState() => _CalCreatePageState();
}

class _CalCreatePageState extends ConsumerState<CalCreatePage> {
  static final DateTime _firstScheduleDate = DateTime(2020, 1, 1);
  static final DateTime _lastScheduleDate = DateTime(2035, 12, 31);
  static const int _maxMusicCount = 10;
  static const int _maxFileCount = 10;
  static const int _maxUploadFileBytes = 50 * 1024 * 1024;
  static const int _maxUploadRequestBytes = 300 * 1024 * 1024;
  static const Set<String> _allowedUploadExtensions = {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'heic',
    'mp3',
    'wav',
    'm4a',
    'aac',
    'ogg',
    'flac',
    'mp4',
    'mov',
    'avi',
    'pdf',
    'zip',
    'hwp',
    'docx',
  };

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _startTimeController = TextEditingController();
  final TextEditingController _endTimeController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  late final DateTime _defaultCreateDate;

  int? _selectedLocationId;

  final List<_SelectedMember> _selectedMembers = <_SelectedMember>[];
  final List<_SelectedMusic> _selectedMusics = <_SelectedMusic>[];
  final List<_SelectedFile> _selectedFiles = <_SelectedFile>[];
  final List<ScheduleDetailFile> _retainedFiles = <ScheduleDetailFile>[];

  bool _showValidation = false;
  bool _membersWereEdited = false;
  bool _isLoadingInitialMembers = false;

  bool get _isEditMode => widget.initialSchedule != null;

  int get _fileCount => _retainedFiles.length + _selectedFiles.length;

  bool get _hasTitle => _titleController.text.trim().isNotEmpty;

  bool get _hasValidTimeRange {
    // 시작/종료 시간은 각각 선택 사항입니다.
    // 두 시간을 모두 선택한 경우에만 앞뒤 순서를 검사합니다.
    if (_endTime?.hour == 0) return false;
    if (_startTime == null || _endTime == null) return true;
    if (_selectedDate == null) return false;

    final startsAt = _combineDateAndTime(_selectedDate!, _startTime!);
    final endsAt = _combineDateAndTime(_selectedDate!, _endTime!);
    // 다음 날 00시로 넘기지 않고 선택한 날짜 안에서만 종료하도록 합니다.
    return endsAt.isAfter(startsAt);
  }

  bool get _canSubmit {
    return _hasTitle &&
        _selectedDate != null &&
        _startTime != null &&
        _endTime != null &&
        _hasValidTimeRange &&
        _selectedMembers.isNotEmpty;
  }

  Set<int> get _initialParticipantUserIds =>
      widget.initialSchedule?.participants
          .map((participant) => participant.userId)
          .toSet() ??
      const <int>{};

  Set<int> get _currentParticipantUserIds =>
      _selectedMembers.map((member) => member.userId).whereType<int>().toSet();

  bool get _participantsChanged {
    if (!_isEditMode || !_membersWereEdited) {
      return false;
    }

    return !_sameIntSets(
      _initialParticipantUserIds,
      _currentParticipantUserIds,
    );
  }

  bool get _hasChanges {
    final initial = widget.initialSchedule;
    if (initial == null) {
      return false;
    }

    if (_titleController.text.trim() != initial.title.trim()) {
      return true;
    }

    if (_nullableTrimmedText(_contentController.text) !=
        _nullableTrimmedText(initial.content ?? '')) {
      return true;
    }

    if (_selectedLocationId != initial.locationId) {
      return true;
    }

    if (_selectedDate == null) return true;

    final currentStartsAt = _scheduleStartsAt(_selectedDate!);
    final currentEndsAt = _scheduleEndsAt(_selectedDate!);
    if (!_sameLocalMinute(currentStartsAt, initial.startsAt) ||
        !_sameLocalMinute(currentEndsAt, initial.endsAt)) {
      return true;
    }

    if (_participantsChanged) {
      return true;
    }

    if (_selectedMusics.length != initial.musics.length) {
      return true;
    }

    for (var index = 0; index < _selectedMusics.length; index++) {
      final current = _selectedMusics[index];
      final original = initial.musics[index];
      if (current.existingMusicId != original.musicId ||
          current.title != (original.musicTitle ?? '제목 없음') ||
          current.artist != (original.musicArtist ?? '아티스트 정보 없음') ||
          current.previewUrl != original.musicPreviewUrl) {
        return true;
      }
    }

    if (_selectedFiles.isNotEmpty) {
      return true;
    }

    final initialFileIds = initial.files.map((file) => file.fileId).toSet();
    final retainedFileIds = _retainedFiles.map((file) => file.fileId).toSet();
    if (!_sameIntSets(initialFileIds, retainedFileIds)) {
      return true;
    }

    return false;
  }

  bool get _hasDraft {
    if (_isEditMode) {
      return _hasChanges;
    }

    return _titleController.text.trim().isNotEmpty ||
        _selectedDate != _defaultCreateDate ||
        _selectedLocationId != null ||
        _locationController.text.trim().isNotEmpty ||
        _startTime != null ||
        _endTime != null ||
        _contentController.text.trim().isNotEmpty ||
        _selectedMembers.isNotEmpty ||
        _selectedMusics.isNotEmpty ||
        _selectedFiles.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    FocusManager.instance.primaryFocus?.unfocus();
    // 새 화면 진입 시 기존 입력창의 포커스를 정리하고 키보드를 닫습니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) FocusScope.of(context).unfocus();
    });
    final now = DateTime.now();
    _defaultCreateDate = DateUtils.dateOnly(widget.initialDate ?? now);
    if (!_isEditMode) {
      _selectedDate = _defaultCreateDate;
      _dateController.text = _formatDate(_defaultCreateDate);
    }
    _applyInitialSchedule();
  }

  void _applyInitialSchedule() {
    final schedule = widget.initialSchedule;
    if (schedule == null) {
      return;
    }

    final startsAt = schedule.startsAt.toLocal();
    final endsAt = schedule.endsAt.toLocal();

    _titleController.text = schedule.title;
    _contentController.text = schedule.content ?? '';
    _selectedDate = DateUtils.dateOnly(startsAt);
    _startTime = TimeOfDay.fromDateTime(startsAt);
    _endTime = TimeOfDay.fromDateTime(endsAt);
    _startTimeController.text = _formatTime(_startTime!);
    _endTimeController.text = _formatTime(_endTime!);
    _dateController.text = _formatDate(startsAt);
    _selectedLocationId = schedule.locationId;

    _selectedMusics.addAll(
      schedule.musics.map(
        (music) => _SelectedMusic(
          existingMusicId: music.musicId,
          title: music.musicTitle ?? '제목 없음',
          artist: music.musicArtist ?? '아티스트 정보 없음',
          previewUrl: music.musicPreviewUrl,
        ),
      ),
    );
    _retainedFiles.addAll(schedule.files);
    _isLoadingInitialMembers = schedule.participants.isNotEmpty;

    if (schedule.participants.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadInitialMembers();
      });
    }

    if (schedule.locationId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadInitialLocationName(schedule.locationId!);
      });
    }
  }

  Future<void> _loadInitialLocationName(int locationId) async {
    try {
      final location = await ref.read(
        locationDetailProvider(locationId).future,
      );
      if (!mounted || _selectedLocationId != locationId) {
        return;
      }

      _locationController.text = _displayLocationName(location);
    } catch (_) {
      if (!mounted || _selectedLocationId != locationId) {
        return;
      }
      _locationController.text = '장소 ID $locationId';
    }
  }

  Future<void> _loadInitialMembers() async {
    final schedule = widget.initialSchedule;
    if (schedule == null || schedule.participants.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoadingInitialMembers = false;
        });
      }
      return;
    }

    await ref.read(memberSelectionProvider.notifier).loadMembers(force: true);
    final blockedUserIds = await _loadBlockedUserIds();
    if (!mounted) return;

    final memberState = ref.read(memberSelectionProvider);
    final membersByUserId = <int, TeamMemberSearchResult>{
      for (final member in memberState.members)
        if (member.userId != null) member.userId!: member,
    };

    final hydratedMembers = schedule.participants
        .map((participant) {
          final member = membersByUserId[participant.userId];
          if (member == null) {
            return _SelectedMember(
              userPublicId: participant.userPublicId,
              userId: participant.userId,
              name: participant.name,
              part: '멤버',
              profileImageUrl: participant.profileImageUrl,
              isBlocked: blockedUserIds.contains(participant.userPublicId),
            );
          }

          final viewMember = MemberSelectionMember(
            id: member.userPublicId,
            userId: member.userId,
            name: member.userName,
            role: MemberSelectionRole.fromApiValue(member.teamRole),
            profileImageUrl: member.profileImageUrl,
            position: member.position,
          );

          return _SelectedMember(
            userPublicId: viewMember.id,
            userId: viewMember.userId,
            name: viewMember.name,
            part: _memberPart(viewMember),
            profileImageUrl: viewMember.profileImageUrl,
          );
        })
        .toList(growable: false);

    setState(() {
      _selectedMembers
        ..clear()
        ..addAll(hydratedMembers);
      _isLoadingInitialMembers = false;
    });
  }

  Future<Set<String>> _loadBlockedUserIds() async {
    try {
      final users = await ref.read(blockApiProvider).getBlockedUsers();
      return users.map((user) => user.userPublicId).toSet();
    } catch (_) {
      return const <String>{};
    }
  }

  Future<bool> _confirmDiscardIfNeeded() async {
    FocusScope.of(context).unfocus();

    if (!_hasDraft) {
      return true;
    }

    final shouldDiscard = await AppPopup.show(
      context,
      title: '작성을 중단하시겠습니까?',
      content: '중단 시, 작성된 내용은\n저장되지 않습니다.',
      buttonNum: ButtonNum.two,
      buttonSymmetric: ButtonSymmetric.horizontal,
      warningType: WarningType.circle,
      contentType: ContentType.small,
      confirmText: '확인',
      cancelText: '취소',
      barrierDismissible: false,
    );
    FocusManager.instance.primaryFocus?.unfocus();

    return shouldDiscard == true;
  }

  Future<void> _handleClose() async {
    final canClose = await _confirmDiscardIfNeeded();

    if (!mounted || !canClose) {
      return;
    }

    Navigator.of(context).pop();
  }

  Future<bool> _handleSystemBack() async {
    final mutationState = ref.read(calMutationProvider);

    if (mutationState.isLoading) {
      return false;
    }

    return _confirmDiscardIfNeeded();
  }

  String? get _titleErrorText {
    if (!_showValidation || _hasTitle) return null;
    return '일정 이름을 입력해주세요.';
  }

  String? get _dateErrorText {
    if (!_showValidation || _selectedDate != null) return null;
    return '날짜를 선택해주세요.';
  }

  String? get _endTimeErrorText {
    if (!_showValidation || _hasValidTimeRange) return null;
    return '끝나는 시간은 당일 오전 1시부터 오후 11시 59분까지, 시작 시간 이후로 설정해주세요.';
  }

  String? get _membersErrorText {
    if (!_showValidation || _selectedMembers.isNotEmpty) return null;
    return '참여 인원을 선택해주세요.';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _locationController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    FocusScope.of(context).unfocus();

    final selectedDate = await AppTimeBottomSheet.showDatePicker(
      context,
      title: '일정 날짜 선택',
      initialDate: _selectedDate ?? DateTime.now(),
      startYear: _firstScheduleDate.year,
      maxDate: _lastScheduleDate,
    );
    // 시트가 닫힐 때 이전 입력창으로 포커스가 돌아와 키보드가 다시 열리지 않게 합니다.
    FocusManager.instance.primaryFocus?.unfocus();

    if (!mounted || selectedDate == null) return;

    setState(() {
      _selectedDate = DateUtils.dateOnly(selectedDate);
      _dateController.text = _formatDate(selectedDate);
    });
  }

  Future<void> _selectStartTime() async {
    FocusScope.of(context).unfocus();

    final currentHour = TimeOfDay.now().hour;
    final selectedTime = await AppTimeBottomSheet.showTimePicker(
      context,
      title: '시작 시간 선택',
      // 최초 진입 때만 현재 '시'와 00분을 제안합니다.
      // 사용자가 확인하기 전까지 입력창의 값은 비어 있습니다.
      initialTime: _startTime ?? TimeOfDay(hour: currentHour, minute: 0),
    );
    FocusManager.instance.primaryFocus?.unfocus();

    if (!mounted || selectedTime == null) return;

    setState(() {
      _startTime = selectedTime;
      _startTimeController.text = _formatTime(selectedTime);
      // 종료 시간이 비어 있거나 시작 시간 이전이 되면 시작 +1시간으로 자동 입력합니다.
      // 23시 시작은 같은 날 24시가 없으므로 23:59로 입력합니다.
      final currentEnd = _endTime;
      final startMinutes = selectedTime.hour * 60 + selectedTime.minute;
      if (currentEnd == null ||
          currentEnd.hour * 60 + currentEnd.minute <= startMinutes) {
        final autoEnd = selectedTime.hour == 23
            ? const TimeOfDay(hour: 23, minute: 59)
            : TimeOfDay(
                hour: selectedTime.hour + 1,
                minute: selectedTime.minute,
              );
        _endTime = autoEnd;
        _endTimeController.text = _formatTime(autoEnd);
      }
    });
  }

  Future<void> _selectEndTime() async {
    FocusScope.of(context).unfocus();

    final currentHour = TimeOfDay.now().hour;
    final selectedTime = await AppTimeBottomSheet.showTimePicker(
      context,
      title: '끝나는 시간 선택',
      initialTime:
          _endTime ??
          (_startTime == null
              ? TimeOfDay(hour: currentHour, minute: 0)
              : _startTime!.hour == 23
              ? const TimeOfDay(hour: 23, minute: 59)
              : TimeOfDay(
                  hour: _startTime!.hour + 1,
                  minute: _startTime!.minute,
                )),
      excludeMidnightHour: true,
    );
    FocusManager.instance.primaryFocus?.unfocus();

    if (!mounted || selectedTime == null) return;

    setState(() {
      _endTime = selectedTime;
      _endTimeController.text = _formatTime(selectedTime);
    });
  }

  Future<void> _submitSchedule() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _showValidation = true;
    });

    if (!_canSubmit) return;

    final selectedDate = _selectedDate!;
    final startsAt = _scheduleStartsAt(selectedDate);
    final endsAt = _scheduleEndsAt(selectedDate);
    final notifier = ref.read(calMutationProvider.notifier);

    final result = _isEditMode
        ? await notifier.updateSchedule(
            scheduleId: widget.initialSchedule!.scheduleId,
            request: ScheduleUpdateRequest(
              locationId: _selectedLocationId,
              title: _titleController.text.trim(),
              // 기존 설명만 삭제할 때도 서버가 변경으로 감지하도록
              // 수정 요청에서는 null 대신 빈 문자열을 보냅니다.
              content: _contentController.text.trim(),
              startsAt: startsAt,
              endsAt: endsAt,
              participantUserIds: _participantsChanged
                  ? _selectedMembers
                        .map((member) => member.userId)
                        .whereType<int>()
                        .toList(growable: false)
                  : null,
              retainMusicIds: _selectedMusics
                  .where((music) => (music.existingMusicId ?? 0) > 0)
                  .map((music) => music.existingMusicId!)
                  .toList(growable: false),
              musics: _selectedMusics
                  .where((music) => (music.existingMusicId ?? 0) <= 0)
                  .map(
                    (music) => ScheduleUpdateMusicRequest(
                      musicTitle: music.title,
                      musicArtist: music.artist,
                      musicPreviewUrl: music.previewUrl,
                    ),
                  )
                  .toList(growable: false),
              retainFileIds: _retainedFiles
                  .map((file) => file.fileId)
                  .toList(growable: false),
            ),
            newFilePaths: _selectedFiles
                .map((file) => file.path)
                .toList(growable: false),
            newFileNamesByPath: <String, String>{
              for (final file in _selectedFiles) file.path: file.uploadName,
            },
          )
        : await notifier.createSchedule(
            request: ScheduleCreateRequest(
              locationId: _selectedLocationId,
              title: _titleController.text.trim(),
              content: _nullableTrimmedText(_contentController.text),
              startsAt: startsAt,
              endsAt: endsAt,
              participantUserIds: _selectedMembers
                  .map((member) => member.userId)
                  .whereType<int>()
                  .toList(growable: false),
              musics: _selectedMusics
                  .map(
                    (music) => ScheduleCreateMusicRequest(
                      musicTitle: music.title,
                      musicArtist: music.artist,
                      musicPreviewUrl: music.previewUrl,
                    ),
                  )
                  .toList(growable: false),
            ),
            filePaths: _selectedFiles
                .map((file) => file.path)
                .toList(growable: false),
            fileNamesByPath: <String, String>{
              for (final file in _selectedFiles) file.path: file.uploadName,
            },
          );

    if (!mounted) return;

    if (result == null) {
      final errorMessage =
          ref.read(calMutationProvider).errorMessage ??
          (_isEditMode ? '일정 수정에 실패했습니다.' : '일정 생성에 실패했습니다.');

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
      return;
    }

    final cachedMusics = List<ScheduleDetailMusic>.generate(
      _selectedMusics.length,
      (index) {
        final music = _selectedMusics[index];
        final existingId = music.existingMusicId;

        return ScheduleDetailMusic(
          musicId: existingId != null && existingId > 0
              ? existingId
              : -(index + 1),
          musicTitle: music.title,
          musicArtist: music.artist,
          musicPreviewUrl: music.previewUrl,
        );
      },
      growable: false,
    );
    ref
        .read(calScheduleMusicCacheProvider.notifier)
        .setMusics(result.scheduleId, cachedMusics);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEditMode ? '일정이 수정되었습니다.' : '일정이 생성되었습니다.')),
    );

    Navigator.of(context).pop(result);
  }

  Future<void> _openLocationSelector() async {
    FocusScope.of(context).unfocus();
    final selectedLocation = await Navigator.of(context).push<LocationData>(
      MaterialPageRoute(
        builder: (_) =>
            const LocationSearchPage(returnRegisteredLocationOnSelect: true),
      ),
    );
    FocusManager.instance.primaryFocus?.unfocus();

    if (!mounted || selectedLocation == null) {
      return;
    }

    setState(() {
      _selectedLocationId = selectedLocation.locationId;
      _locationController.text = _displayLocationName(selectedLocation);
    });
  }

  Future<void> _openMemberSelector() async {
    FocusScope.of(context).unfocus();
    final selected = await Navigator.of(context)
        .push<List<MemberSelectionMember>>(
          MaterialPageRoute(
            builder: (_) => MemberSelectionPage(
              initialSelectedMemberIds: _selectedMembers
                  .map((member) => member.userPublicId)
                  .where((id) => id.isNotEmpty)
                  .toSet(),
              initialSelectedUserIds: _membersWereEdited
                  ? _selectedMembers
                        .map((member) => member.userId)
                        .whereType<int>()
                        .toSet()
                  : widget.initialSchedule?.participants
                            .map((participant) => participant.userId)
                            .toSet() ??
                        const <int>{},
            ),
          ),
        );
    FocusManager.instance.primaryFocus?.unfocus();

    if (!mounted || selected == null) {
      return;
    }

    // 차단한 참여자는 선택 화면에 나오지 않으므로 그대로 유지한다.
    final blockedMembers = _selectedMembers
        .where((member) => member.isBlocked)
        .toList(growable: false);

    setState(() {
      _selectedMembers
        ..clear()
        ..addAll(blockedMembers)
        ..addAll(
          selected.map(
            (member) => _SelectedMember(
              userPublicId: member.id,
              userId: member.userId,
              name: member.name,
              part: _memberPart(member),
              profileImageUrl: member.profileImageUrl,
            ),
          ),
        );
      _membersWereEdited = true;
    });
  }

  Future<void> _openMusicSelector() async {
    FocusScope.of(context).unfocus();
    if (_selectedMusics.length >= _maxMusicCount) {
      _showLimitMessage('음원은 최대 $_maxMusicCount개까지 추가할 수 있습니다.');
      return;
    }

    final selectedMusic = await Navigator.of(context).push<MusicSearchResult>(
      MaterialPageRoute(
        builder: (_) => const MusicSearchPage(returnOnSelect: true),
      ),
    );
    FocusManager.instance.primaryFocus?.unfocus();

    if (!mounted || selectedMusic == null) {
      return;
    }

    final isDuplicate = _selectedMusics.any(
      (music) =>
          music.title == selectedMusic.title &&
          music.artist == selectedMusic.artist &&
          music.previewUrl == selectedMusic.previewUrl,
    );

    if (isDuplicate) {
      _showLimitMessage('이미 추가된 음원입니다.');
      return;
    }

    setState(() {
      _selectedMusics.add(
        _SelectedMusic(
          title: selectedMusic.title,
          artist: selectedMusic.artist,
          previewUrl: selectedMusic.previewUrl,
        ),
      );
    });
  }

  Future<void> _openFileSelector() async {
    FocusScope.of(context).unfocus();
    final remainingCount = _maxFileCount - _fileCount;
    if (remainingCount <= 0) {
      _showLimitMessage('파일은 최대 $_maxFileCount개까지 추가할 수 있습니다.');
      return;
    }

    final pickedFiles = await FilePicker.pickFiles();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!mounted || pickedFiles.isEmpty) {
      return;
    }

    final addedFiles = <_SelectedFile>[];
    var skippedPathCount = 0;
    var hasOversizeFile = false;
    var hasUnsupportedFile = false;
    var exceedsRequestLimit = false;
    var pendingUploadBytes = _selectedFiles.fold<int>(
      0,
      (sum, item) => sum + item.sizeBytes,
    );

    for (final file in pickedFiles) {
      if (addedFiles.length >= remainingCount) break;

      final path = file.path;
      if (path == null || path.trim().isEmpty) {
        skippedPathCount++;
        continue;
      }

      final isDuplicate = _selectedFiles.any((item) => item.path == path);
      if (isDuplicate) continue;

      final extension = _fileExtension(file.name);
      if (!_allowedUploadExtensions.contains(extension)) {
        hasUnsupportedFile = true;
        continue;
      }

      final byteLength = await file.length() ?? 0;
      if (byteLength > _maxUploadFileBytes) {
        hasOversizeFile = true;
        continue;
      }
      if (byteLength <= 0) {
        skippedPathCount++;
        continue;
      }
      if (pendingUploadBytes + byteLength > _maxUploadRequestBytes) {
        exceedsRequestLimit = true;
        continue;
      }

      pendingUploadBytes += byteLength;
      addedFiles.add(
        _SelectedFile.fromFile(
          path: path,
          name: file.name,
          sizeBytes: byteLength,
          sizeText: _formatFileSize(byteLength),
        ),
      );
    }

    if (!mounted) return;

    if (addedFiles.isNotEmpty) {
      setState(() {
        _selectedFiles.addAll(addedFiles);
      });
    }

    if (hasOversizeFile) {
      await _showFileBlockedPopup('50MB를 초과하는 파일은 업로드할 수 없습니다.');
    } else if (exceedsRequestLimit) {
      await _showFileBlockedPopup('한 번에 업로드하는 파일은 총 300MB를 넘을 수 없습니다.');
    } else if (hasUnsupportedFile) {
      await _showFileBlockedPopup('지원하지 않는 파일 형식이 포함되어 있습니다.');
    } else if (pickedFiles.length > remainingCount) {
      _showLimitMessage('파일은 최대 $_maxFileCount개까지 추가할 수 있습니다.');
    } else if (skippedPathCount > 0) {
      _showLimitMessage('업로드할 수 없는 파일은 제외했습니다.');
    }
  }

  Future<void> _showFileBlockedPopup(String content) async {
    if (!mounted) return;
    await AppPopup.show(
      context,
      title: '업로드할 수 없는 파일입니다.',
      content: content,
      warningType: WarningType.triangle,
      confirmText: '확인',
    );
    FocusManager.instance.primaryFocus?.unfocus();
  }

  String _fileExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == fileName.length - 1) return '';
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  void _showLimitMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _removeMember(int index) {
    setState(() {
      _selectedMembers.removeAt(index);
      _membersWereEdited = true;
    });
  }

  void _removeMusic(int index) {
    setState(() {
      _selectedMusics.removeAt(index);
    });
  }

  void _removeSelectedFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  void _renameSelectedFile(int index, String baseName) {
    setState(() {
      _selectedFiles[index] = _selectedFiles[index].copyWithBaseName(baseName);
    });
  }

  void _removeRetainedFile(int index) {
    setState(() {
      _retainedFiles.removeAt(index);
    });
  }

  void _openFilePreview({
    required String fileName,
    required String source,
    String? fileSize,
  }) {
    FocusScope.of(context).unfocus();
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => ScheduleFilePreviewPage(
              fileName: fileName,
              source: source,
              fileSize: fileSize,
              contextTitle: _titleController.text.trim().isEmpty
                  ? null
                  : _titleController.text.trim(),
            ),
          ),
        )
        .whenComplete(() => FocusManager.instance.primaryFocus?.unfocus());
  }

  DateTime? _scheduleStartsAt(DateTime date) {
    final time = _startTime;
    return time == null ? null : _combineDateAndTime(date, time);
  }

  DateTime? _scheduleEndsAt(DateTime date) {
    final endTime = _endTime;
    if (endTime == null) return null;
    return _combineDateAndTime(date, endTime);
  }

  DateTime _combineDateAndTime(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String _formatDate(DateTime date) {
    const weekdays = <String>['월', '화', '수', '목', '금', '토', '일'];
    final weekday = weekdays[date.weekday - 1];
    return '${AppDateTimeFormatter.formatDate(date)} ($weekday)';
  }

  String _formatTime(TimeOfDay time) {
    final isPm = time.hour >= 12;
    final period = isPm ? '오후' : '오전';
    var displayHour = time.hourOfPeriod;
    if (displayHour == 0) displayHour = 12;
    final minute = time.minute.toString().padLeft(2, '0');

    return '$period $displayHour:$minute';
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '${bytes}B';
    }
    final kilobytes = bytes / 1024;
    if (kilobytes < 1024) {
      return '${kilobytes.toStringAsFixed(kilobytes >= 100 ? 0 : 1)}KB';
    }
    final megabytes = kilobytes / 1024;
    return '${megabytes.toStringAsFixed(megabytes >= 100 ? 0 : 1)}MB';
  }

  String _displayLocationName(LocationData location) {
    final name = location.locationName?.trim();
    return name == null || name.isEmpty ? '장소 ID ${location.locationId}' : name;
  }

  String _memberPart(MemberSelectionMember member) {
    final position = member.position?.trim();
    if (position != null && position.isNotEmpty) {
      return position;
    }

    return switch (member.role) {
      MemberSelectionRole.leader => '대표',
      MemberSelectionRole.manager => '운영진',
      MemberSelectionRole.member => '멤버',
    };
  }

  bool _sameIntSets(Set<int> first, Set<int> second) {
    return first.length == second.length && first.containsAll(second);
  }

  bool _sameLocalMinute(DateTime? first, DateTime? second) {
    if (first == null || second == null) return first == second;
    final a = first.toLocal();
    final b = second.toLocal();
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day &&
        a.hour == b.hour &&
        a.minute == b.minute;
  }

  String? _nullableTrimmedText(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(memberSelectionProvider);
    final mutationState = ref.watch(calMutationProvider);
    final isSubmitting = _isEditMode
        ? mutationState.isUpdating
        : mutationState.isCreating;
    final isEditSubmitDisabled =
        _isEditMode && (!_hasChanges || _isLoadingInitialMembers);

    return WillPopScope(
      onWillPop: _handleSystemBack,
      child: Scaffold(
        appBar: AppTopAppBar.closeOnly(
          title: _isEditMode ? '일정 수정하기' : '일정 생성하기',
          onClosePressed: isSubmitting ? null : _handleClose,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.x4,
              horizontal: AppSpacing.x16,
            ),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppTextField(
                          label: '일정 이름',
                          requiredMark: true,
                          hintText: '일정 이름을 작성하세요.',
                          controller: _titleController,
                          textInputAction: TextInputAction.next,
                          errorText: _titleErrorText,
                          onChanged: (_) {
                            setState(() {});
                          },
                        ),
                        const SizedBox(height: AppSpacing.x20),
                        AppTextField(
                          label: '날짜',
                          requiredMark: true,
                          hintText: '날짜를 선택해주세요.',
                          controller: _dateController,
                          readOnly: true,
                          errorText: _dateErrorText,
                          onTap: _selectDate,
                          suffixIcon: SvgPicture.asset(
                            'assets/icons/cal/calendar.svg',
                            width: 20,
                            height: 20,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x20),
                        AppTextField(
                          label: '장소',
                          hintText: '모임 장소를 검색하세요.',
                          controller: _locationController,
                          readOnly: true,
                          onTap: _openLocationSelector,
                          suffixIcon: SvgPicture.asset(
                            'assets/icons/cal/search.svg',
                            width: 20,
                            height: 20,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const _SectionLabel(text: '시간', requiredMark: true),
                            SizedBox(
                              height: 24,
                              child: (_startTime != null || _endTime != null)
                                  ? TextButton(
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _startTime = null;
                                          _endTime = null;
                                          _startTimeController.clear();
                                          _endTimeController.clear();
                                        });
                                      },
                                      child: Text(
                                        '초기화',
                                        style: FontStyles.med14.copyWith(
                                          color: context.grays.gray5,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextField(
                                hintText: '시작 시간',
                                controller: _startTimeController,
                                readOnly: true,
                                onTap: _selectStartTime,
                                suffixIcon: SvgPicture.asset(
                                  'assets/icons/cal/clock.svg',
                                  width: 20,
                                  height: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x10),
                            Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: Text(
                                '-',
                                style: FontStyles.reg18.copyWith(
                                  color: context.grays.gray4,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x10),
                            Expanded(
                              child: AppTextField(
                                hintText: '끝나는 시간',
                                controller: _endTimeController,
                                readOnly: true,
                                errorText: _endTimeErrorText,
                                onTap: _selectEndTime,
                                suffixIcon: SvgPicture.asset(
                                  'assets/icons/cal/clock.svg',
                                  width: 20,
                                  height: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x20),

                        AppTextArea(
                          label: '일정 설명',
                          hintText: '모임에 어울리는 일정 소개글을 작성해주세요.',
                          controller: _contentController,
                          maxLength: 200,
                          fieldHeight: 120,
                          onChanged: (_) {
                            setState(() {});
                          },
                        ),
                        const SizedBox(height: AppSpacing.x20),
                        _SectionLabel(
                          text: _selectedMembers.isEmpty
                              ? '참여 인원'
                              : '참여 인원 (${_selectedMembers.length})',
                          requiredMark: true,
                        ),
                        const SizedBox(height: AppSpacing.x8),
                        _buildMemberSection(),
                        if (_membersErrorText != null) ...[
                          const SizedBox(height: AppSpacing.x4),
                          AppFieldMessage(
                            text: _membersErrorText!,
                            isError: true,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.x20),
                        _SectionLabel(
                          text:
                              '음원 (${_selectedMusics.length}/$_maxMusicCount)',
                        ),
                        const SizedBox(height: AppSpacing.x12),
                        _buildMusicSection(),
                        const SizedBox(height: AppSpacing.x20),
                        _SectionLabel(text: '파일 ($_fileCount/$_maxFileCount)'),
                        const SizedBox(height: AppSpacing.x12),
                        _buildFileSection(),
                        const SizedBox(height: AppSpacing.x16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.x16),
                AppButton(
                  text: _isEditMode ? '수정하기' : '생성하기',
                  width: ButtonWidth.expand,
                  height: ButtonHeight.normal,
                  variant: ButtonVariant.primary,
                  isLoading: isSubmitting,
                  onPressed: isSubmitting || isEditSubmitDisabled
                      ? null
                      : _submitSchedule,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemberSection() {
    if (_isLoadingInitialMembers) {
      return const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_selectedMembers.isEmpty) {
      return AddMemberButton(text: '인원 선택하기', onPressed: _openMemberSelector);
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(top: AppSpacing.x8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...List.generate(_selectedMembers.length, (index) {
            final member = _selectedMembers[index];

            return _MemberInfoButton(
              memberImageUrl: member.profileImageUrl,
              memberName: member.name,
              memberPart: member.part,
              onRemove: () => _removeMember(index),
            );
          }),
          const SizedBox(width: AppSpacing.x8),
          AppAddButton(onPressed: _openMemberSelector),
          const SizedBox(width: AppSpacing.x8),
        ],
      ),
    );
  }

  Widget _buildMusicSection() {
    return Column(
      children: [
        ...List.generate(_selectedMusics.length, (index) {
          final music = _selectedMusics[index];

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x8),
            child: _SelectionRow(
              title: music.title,
              subtitle: music.artist,
              onRemove: () => _removeMusic(index),
            ),
          );
        }),
        if (_selectedMusics.length < _maxMusicCount)
          Center(child: AppAddButton(onPressed: _openMusicSelector)),
      ],
    );
  }

  Widget _buildFileSection() {
    return Column(
      children: [
        ...List.generate(_retainedFiles.length, (index) {
          final file = _retainedFiles[index];

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x8),
            child: _RetainedFileRow(
              fileName: file.originalFileName,
              onTap: () => _openFilePreview(
                fileName: file.originalFileName,
                source: file.cdnUrl,
              ),
              onRemove: () => _removeRetainedFile(index),
            ),
          );
        }),
        ...List.generate(_selectedFiles.length, (index) {
          final file = _selectedFiles[index];

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x8),
            child: _EditableSelectedFileRow(
              key: ValueKey(file.path),
              baseName: file.baseName,
              extension: file.extension,
              fileSize: file.sizeText,
              onNameChanged: (value) => _renameSelectedFile(index, value),
              onRemove: () => _removeSelectedFile(index),
            ),
          );
        }),
        if (_fileCount < _maxFileCount)
          Center(child: AppAddButton(onPressed: _openFileSelector)),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, this.requiredMark = false});

  final String text;
  final bool requiredMark;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = FontStyles.semi16.copyWith(color: colors.onSurface);

    return RichText(
      text: TextSpan(
        style: style,
        children: [
          TextSpan(text: text),
          if (requiredMark)
            TextSpan(
              text: ' *',
              style: style.copyWith(color: colors.primary),
            ),
        ],
      ),
    );
  }
}

class _MemberInfoButton extends StatelessWidget {
  const _MemberInfoButton({
    required this.memberName,
    required this.memberPart,
    required this.memberImageUrl,
    required this.onRemove,
  });

  final String memberName;
  final String memberPart;
  final String? memberImageUrl;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              _MemberProfileImage(imageUrl: memberImageUrl),
              Positioned(
                top: -6,
                right: -6,
                child: GestureDetector(
                  onTap: onRemove,
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          height: 21,
                          width: 21,
                          decoration: ShapeDecoration(
                            color: AppColor.white,
                            shape: const OvalBorder(),
                          ),
                        ),
                        SvgPicture.asset(
                          'assets/icons/cal/delete.svg',
                          width: 30,
                          height: 30,
                          fit: BoxFit.contain,
                          colorFilter: ColorFilter.mode(
                            !isDark ? AppColor.gray6 : AppColor.gray1,
                            BlendMode.srcIn,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x8),
          SizedBox(
            width: 60.0,
            child: Text(
              memberName,
              style: FontStyles.semi18.copyWith(
                color: !isDark ? AppColor.gray1 : AppColor.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            width: 60.0,
            child: Text(
              memberPart,
              style: FontStyles.reg14.copyWith(color: context.grays.gray4),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberProfileImage extends StatelessWidget {
  const _MemberProfileImage({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    const size = 60.0;
    final url = imageUrl?.trim();

    if (url == null || url.isEmpty) {
      return _fallback(context, size);
    }

    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(context, size),
      ),
    );
  }

  Widget _fallback(BuildContext context, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.grays.gray8,
      ),
      alignment: Alignment.center,
      child: Icon(Icons.person, size: 24, color: context.grays.gray5),
    );
  }
}

class _SelectionRow extends StatelessWidget {
  const _SelectionRow({
    required this.title,
    required this.onRemove,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 45),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x16,
        vertical: AppSpacing.x8,
      ),
      decoration: BoxDecoration(
        color: context.grays.gray8,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.reg18.copyWith(
                    color: context.colors.onSurface,
                  ),
                ),
                const SizedBox(width: AppSpacing.x8),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FontStyles.reg14.copyWith(
                      color: context.grays.gray4,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x8),
          GestureDetector(
            onTap: onRemove,
            child: SvgPicture.asset(
              'assets/icons/cal/delete.svg',
              width: 20,
              height: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _RetainedFileRow extends StatelessWidget {
  const _RetainedFileRow({
    required this.fileName,
    required this.onTap,
    required this.onRemove,
  });

  final String fileName;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 45),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x16),
          decoration: BoxDecoration(
            color: context.grays.gray8,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.reg18.copyWith(
                    color: context.colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.x8),
              _FileRemoveButton(fileName: fileName, onRemove: onRemove),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditableSelectedFileRow extends StatelessWidget {
  const _EditableSelectedFileRow({
    super.key,
    required this.baseName,
    required this.extension,
    required this.fileSize,
    required this.onNameChanged,
    required this.onRemove,
  });

  final String baseName;
  final String extension;
  final String fileSize;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 45),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x10),
      decoration: BoxDecoration(
        color: context.grays.gray8,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final nameStyle = FontStyles.reg18.copyWith(
                  color: context.colors.onSurface,
                );
                final textDirection = Directionality.of(context);
                final namePainter = TextPainter(
                  text: TextSpan(
                    text: baseName.isEmpty ? ' ' : baseName,
                    style: nameStyle,
                  ),
                  maxLines: 1,
                  textDirection: textDirection,
                )..layout();
                final extensionPainter = TextPainter(
                  text: TextSpan(text: '.$extension', style: nameStyle),
                  maxLines: 1,
                  textDirection: textDirection,
                )..layout();
                final suffixWidth = extension.isEmpty
                    ? 0.0
                    : extensionPainter.width + AppSpacing.x8;
                final availableNameWidth = (constraints.maxWidth - suffixWidth)
                    .clamp(24.0, double.infinity)
                    .toDouble();
                final nameWidth = (namePainter.width + AppSpacing.x8)
                    .clamp(24.0, availableNameWidth)
                    .toDouble();
                namePainter.dispose();
                extensionPainter.dispose();

                return Row(
                  children: [
                    SizedBox(
                      width: nameWidth,
                      child: TextFormField(
                        initialValue: baseName,
                        onChanged: onNameChanged,
                        maxLines: 1,
                        cursorColor: context.colors.primary,
                        style: nameStyle,
                        decoration: const InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      ),
                    ),
                    if (extension.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.x4),
                      Text('.$extension', style: nameStyle),
                    ],
                  ],
                );
              },
            ),
          ),
          if (fileSize.trim().isNotEmpty) ...[
            const SizedBox(width: AppSpacing.x8),
            Text(
              fileSize,
              style: FontStyles.reg16.copyWith(color: context.grays.gray5),
            ),
          ],
          const SizedBox(width: AppSpacing.x8),
          _FileRemoveButton(
            fileName: extension.isEmpty ? baseName : '$baseName.$extension',
            onRemove: onRemove,
          ),
        ],
      ),
    );
  }
}

class _FileRemoveButton extends StatelessWidget {
  const _FileRemoveButton({required this.fileName, required this.onRemove});

  final String fileName;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$fileName 삭제',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRemove,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.x4),
          child: SvgPicture.asset(
            'assets/icons/cal/delete.svg',
            width: 20,
            height: 20,
          ),
        ),
      ),
    );
  }
}

class _SelectedMember {
  const _SelectedMember({
    required this.userPublicId,
    required this.name,
    required this.part,
    this.userId,
    this.profileImageUrl,
    this.isBlocked = false,
  });

  final String userPublicId;

  /// 백엔드 팀 멤버 목록 응답에 userId가 추가되면 일정 생성/수정의
  /// participantUserIds에 연결하기 위해 함께 보관한다.
  final int? userId;

  final String name;
  final String part;
  final String? profileImageUrl;
  final bool isBlocked;
}

class _SelectedMusic {
  const _SelectedMusic({
    required this.title,
    required this.artist,
    this.previewUrl,
    this.existingMusicId,
  });

  final String title;
  final String artist;
  final String? previewUrl;
  final int? existingMusicId;
}

class _SelectedFile {
  const _SelectedFile({
    required this.path,
    required this.originalName,
    required this.baseName,
    required this.extension,
    required this.sizeBytes,
    required this.sizeText,
  });

  factory _SelectedFile.fromFile({
    required String path,
    required String name,
    required int sizeBytes,
    required String sizeText,
  }) {
    final dotIndex = name.lastIndexOf('.');
    final hasExtension = dotIndex > 0 && dotIndex < name.length - 1;

    return _SelectedFile(
      path: path,
      originalName: name,
      baseName: hasExtension ? name.substring(0, dotIndex) : name,
      extension: hasExtension ? name.substring(dotIndex + 1) : '',
      sizeBytes: sizeBytes,
      sizeText: sizeText,
    );
  }

  final String path;
  final String originalName;
  final String baseName;
  final String extension;
  final int sizeBytes;
  final String sizeText;

  String get uploadName {
    final trimmedBaseName = baseName.trim();
    final resolvedBaseName = trimmedBaseName.isEmpty
        ? _fallbackBaseName(originalName)
        : trimmedBaseName;

    return extension.isEmpty
        ? resolvedBaseName
        : '$resolvedBaseName.$extension';
  }

  _SelectedFile copyWithBaseName(String value) {
    return _SelectedFile(
      path: path,
      originalName: originalName,
      baseName: value,
      extension: extension,
      sizeBytes: sizeBytes,
      sizeText: sizeText,
    );
  }

  static String _fallbackBaseName(String name) {
    final dotIndex = name.lastIndexOf('.');
    if (dotIndex <= 0) {
      return name;
    }
    return name.substring(0, dotIndex);
  }
}
