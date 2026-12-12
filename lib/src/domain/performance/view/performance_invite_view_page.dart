// lib/src/domain/performance/view/performance_invite_view_page.dart

import 'dart:async';
import 'dart:typed_data';

import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/core/theme/app_theme.dart';
import 'package:beatit_front_app/src/core/utils/platform_media_image_saver.dart';
import 'package:beatit_front_app/src/domain/performance/model/performance_detail_response_model.dart';
import 'package:beatit_front_app/src/domain/performance/model/performance_invitation_view_model.dart';
import 'package:beatit_front_app/src/domain/performance/provider/performance_invitation_provider.dart';
import 'package:beatit_front_app/src/domain/performance/util/performance_link_share.dart';
import 'package:beatit_front_app/src/domain/performance/widget/performance_image_capture.dart';
import 'package:beatit_front_app/src/domain/performance/widget/performance_invitation_actions.dart';
import 'package:beatit_front_app/src/domain/performance/widget/performance_invitation_export.dart';
import 'package:beatit_front_app/src/domain/performance/widget/performance_invitation_hero.dart';
import 'package:beatit_front_app/src/domain/performance/widget/performance_invitation_scroll_arrow.dart';
import 'package:beatit_front_app/src/domain/performance/widget/performance_invitation_ticket.dart';
import 'package:beatit_front_app/src/domain/performance/widget/performance_setlist_image_exporter.dart';
import 'package:beatit_front_app/src/domain/performance/widget/performance_setlist_section.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:just_audio/just_audio.dart';

/// 서버의 모바일 초대장 API에서 셋리스트를 읽은 뒤 기존 UI에 전달한다.
/// 디버그용 로컬 미리보기에서는 fetchFromApi: false로 기존 Mock 데이터를 사용한다.
class PerformanceInviteViewPage extends ConsumerWidget {
  const PerformanceInviteViewPage({
    super.key,
    required this.performance,
    this.fetchFromApi = true,
  });

  final PerformanceDetailModel performance;
  final bool fetchFromApi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!fetchFromApi) {
      return _PerformanceInviteViewContent(performance: performance);
    }

    final invitationAsync = ref.watch(
      performanceInvitationProvider(performance.performancePublicId),
    );
    return invitationAsync.when(
      data: (invitation) => _PerformanceInviteViewContent(
        performance: performance.withInvitationResponse(invitation),
      ),
      loading: () => const _PerformanceInvitationLoadState(),
      error: (error, stackTrace) => _PerformanceInvitationLoadState(
        errorMessage: '초대장 정보를 불러오지 못했습니다.',
        onRetry: () => ref.invalidate(
          performanceInvitationProvider(performance.performancePublicId),
        ),
      ),
    );
  }
}

class _PerformanceInvitationLoadState extends StatelessWidget {
  const _PerformanceInvitationLoadState({this.errorMessage, this.onRetry});

  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            leading: BackButton(
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          body: Center(
            child: errorMessage == null
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errorMessage!, textAlign: TextAlign.center),
                      const SizedBox(height: AppSpacing.x16),
                      TextButton(
                        onPressed: onRetry,
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// 기존 티켓 캐러셀·셋리스트 슬리버 구조를 유지하면서 저장 및 재생을 보완한다.
class _PerformanceInviteViewContent extends StatefulWidget {
  const _PerformanceInviteViewContent({required this.performance});

  final PerformanceDetailModel performance;

  @override
  State<_PerformanceInviteViewContent> createState() =>
      _PerformanceInviteViewContentState();
}

class _PerformanceInviteViewContentState
    extends State<_PerformanceInviteViewContent>
    with TickerProviderStateMixin {
  static const double _arrowHeight = 80;
  static final int _lastTicketIndex = InvitationTicketFace.values.length - 1;
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _entranceController;
  late final Animation<double> _entrance;
  // 첫 진입 후 티켓을 만지기 전까지 티켓·화살표를 반복해서 강조한다.
  late final AnimationController _hintController;
  late final Animation<double> _hint;
  Timer? _entranceTimer;
  int _currentTicket = 0;
  bool _isTicketTouched = false;
  bool _isLowerSectionVisible = false;
  bool _isProgrammaticScroll = false;
  int _selectedTeamIndex = 0;
  bool _showAllSongs = false;
  double _heroHeight = 0;
  bool _isSharing = false;

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _playerStateSubscription;
  int? _playingSongIndex;
  bool _isPlaying = false;
  bool _isLoadingPreview = false;
  bool _isStoppingPreview = false;
  int _previewRequestId = 0;

  List<PerformanceSetlistTeam> get _teams =>
      widget.performance.invitationCard?.setlist ?? const [];

  List<PerformanceSetlistSong> get _selectedSongs {
    if (_teams.isEmpty || _selectedTeamIndex >= _teams.length) return const [];
    return _teams[_selectedTeamIndex].musics;
  }

  bool get _hasSetlist => _teams.any((team) => team.musics.isNotEmpty);

  // 1·2번째 티켓에서는 스크롤을 막고, 3번째 티켓에서만 아래로 내려갈 수 있다.
  bool get _isOnLastTicket => _currentTicket == _lastTicketIndex;

  int get _visibleSongCount =>
      _showAllSongs || _selectedSongs.length <= 10 ? _selectedSongs.length : 10;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    _entrance = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _hint = _hintController.drive(
      TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween(
            begin: 0.0,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeInOut)),
          weight: 50,
        ),
        TweenSequenceItem(
          tween: Tween(
            begin: 1.0,
            end: 0.0,
          ).chain(CurveTween(curve: Curves.easeInOut)),
          weight: 50,
        ),
      ]),
    );
    _entranceTimer = Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      _entranceController.forward();
      if (!_isTicketTouched) _hintController.repeat();
    });
    _scrollController.addListener(_syncArrowWithScroll);
    _playerStateSubscription = _player.playerStateStream.listen((state) {
      if (!mounted || _playingSongIndex == null || _isStoppingPreview) return;
      if (state.processingState == ProcessingState.completed) {
        setState(() {
          _playingSongIndex = null;
          _isPlaying = false;
          _isLoadingPreview = false;
        });
        return;
      }
      final buffering =
          state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      final playing =
          state.playing && state.processingState == ProcessingState.ready;
      if (_isLoadingPreview != buffering || _isPlaying != playing) {
        setState(() {
          _isLoadingPreview = buffering;
          _isPlaying = playing;
        });
      }
    });
  }

  void _onTicketChanged(int index) {
    if (!_isTicketTouched) {
      _isTicketTouched = true;
      _hintController
        ..stop()
        ..reset();
    }
    setState(() => _currentTicket = index);
    if (!_isOnLastTicket &&
        _scrollController.hasClients &&
        _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _syncArrowWithScroll() {
    if (!_scrollController.hasClients || _isProgrammaticScroll) return;
    final target = _heroHeight.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    final expanded = target > 0 && _scrollController.offset >= target * 0.65;
    if (expanded != _isLowerSectionVisible) {
      setState(() => _isLowerSectionVisible = expanded);
    }
  }

  Future<void> _stopSongPreview() async {
    if (_isStoppingPreview) return;
    _isStoppingPreview = true;
    ++_previewRequestId;
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('[PerformanceInviteView] preview stop failed: $error');
    } finally {
      if (mounted) {
        setState(() {
          _playingSongIndex = null;
          _isPlaying = false;
          _isLoadingPreview = false;
        });
      }
      _isStoppingPreview = false;
    }
  }

  Future<void> _toggleSongPreview(
    int index,
    PerformanceSetlistSong song,
  ) async {
    if (_playingSongIndex == index) {
      await _stopSongPreview();
      return;
    }

    final rawUrl = song.musicPreviewUrl?.trim();
    final uri = rawUrl == null ? null : Uri.tryParse(rawUrl);
    final validUrl =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    if (!validUrl) {
      _notify('미리듣기 음원이 없습니다.');
      return;
    }

    final requestId = ++_previewRequestId;
    setState(() {
      _playingSongIndex = index;
      _isPlaying = false;
      _isLoadingPreview = true;
    });

    try {
      await _player.stop();
      if (!mounted || requestId != _previewRequestId) return;
      await _player.setUrl(rawUrl!);
      if (!mounted || requestId != _previewRequestId) return;
      await _player.seek(Duration.zero);
      if (!mounted || requestId != _previewRequestId) return;
      setState(() => _isLoadingPreview = false);
      unawaited(_player.play());
    } catch (error, stackTrace) {
      debugPrint('[PerformanceInviteView] preview load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted || requestId != _previewRequestId) return;
      setState(() {
        _playingSongIndex = null;
        _isPlaying = false;
        _isLoadingPreview = false;
      });
      _notify('미리듣기 음원을 불러오지 못했습니다.');
    }
  }

  @override
  void dispose() {
    ++_previewRequestId;
    unawaited(_playerStateSubscription?.cancel());
    unawaited(_player.dispose());
    _entranceTimer?.cancel();
    _hintController.dispose();
    (_entrance as CurvedAnimation).dispose();
    _entranceController.dispose();
    _scrollController.removeListener(_syncArrowWithScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _toggleScroll() async {
    if (!_scrollController.hasClients ||
        !_isOnLastTicket ||
        _isProgrammaticScroll ||
        !_entranceController.isCompleted) {
      return;
    }
    final goingUp = _isLowerSectionVisible;
    final target = goingUp
        ? 0.0
        : _heroHeight.clamp(0.0, _scrollController.position.maxScrollExtent);
    setState(() => _isLowerSectionVisible = !goingUp);
    _isProgrammaticScroll = true;
    try {
      await _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    } finally {
      _isProgrammaticScroll = false;
      if (mounted) _syncArrowWithScroll();
    }
  }

  Rect _shareAnchor() {
    final size = MediaQuery.sizeOf(context);
    return Rect.fromLTWH(size.width / 2, size.height / 2, 1, 1);
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveInvitationImage() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final bytes = await PerformanceImageCapture.capture(
        context: context,
        width: PerformanceInvitationExport.imageWidth,
        child: PerformanceInvitationExport(performance: widget.performance),
      );
      if (!mounted) return;

      final fileName =
          'beatit_invitation_${DateTime.now().millisecondsSinceEpoch}.png';
      final outcome = await PlatformMediaImageSaver.savePngBytes(
        bytes: bytes,
        fileName: fileName,
        sharePositionOrigin: _shareAnchor(),
      );
      if (!mounted) return;
      if (outcome == PlatformImageSaveOutcome.savedToGallery) {
        _notify('초대장 이미지를 갤러리에 저장했습니다.');
      } else {
        _notify('초대장 공유를 마쳤습니다. 사진 앱 저장 여부를 확인해주세요.');
      }
    } catch (error, stackTrace) {
      debugPrint('[초대장 이미지 저장] 실패: $error');
      debugPrintStack(stackTrace: stackTrace);
      _notify('초대장 이미지 저장에 실패했습니다: $error');
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _shareSetlist() async {
    if (_isSharing) return;
    final exportTeams = _teams
        .asMap()
        .entries
        .where((entry) => entry.value.musics.isNotEmpty)
        .toList();
    if (exportTeams.isEmpty) {
      _notify('저장할 셋리스트 곡이 없습니다.');
      return;
    }

    setState(() => _isSharing = true);
    final failures = <String>[];
    final images = <({Uint8List bytes, String fileName})>[];
    final savedAt = DateTime.now().millisecondsSinceEpoch;

    final loadingEntry = OverlayEntry(
      builder: (_) => const Positioned.fill(
        child: ColoredBox(
          color: AppColor.black,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(loadingEntry);
    var loadingRemoved = false;
    void removeLoading() {
      if (loadingRemoved) return;
      loadingRemoved = true;
      loadingEntry.remove();
      loadingEntry.dispose();
    }

    try {
      for (final entry in exportTeams) {
        if (!mounted) break;
        final team = entry.value;
        final teamLabel = team.teamName.trim().isEmpty
            ? '${entry.key + 1}팀'
            : team.teamName;
        final safeName = teamLabel.replaceAll(
          RegExp(r'[^a-zA-Z0-9가-힣_-]'),
          '_',
        );
        final fileName =
            'beatit_setlist_${savedAt}_${entry.key + 1}_$safeName.png';

        try {
          final Uint8List bytes = await PerformanceSetlistImageExporter.export(
            context: context,
            team: team,
          );
          debugPrint(
            '[셋리스트 저장] $teamLabel: '
            '${team.musics.length}곡, ${bytes.length} bytes',
          );
          images.add((bytes: bytes, fileName: fileName));
        } catch (error, stackTrace) {
          debugPrint('[셋리스트 저장] $teamLabel 실패: $error');
          debugPrintStack(stackTrace: stackTrace);
          failures.add('$teamLabel: $error');
        }
      }

      if (!mounted) return;
      if (defaultTargetPlatform == TargetPlatform.iOS) removeLoading();

      var gallerySaved = 0;
      var shared = 0;
      if (images.isNotEmpty) {
        try {
          final outcome = await PlatformMediaImageSaver.savePngBatch(
            images: images,
            sharePositionOrigin: _shareAnchor(),
          );
          if (outcome == PlatformImageSaveOutcome.savedToGallery) {
            gallerySaved = images.length;
          } else {
            shared = images.length;
          }
        } catch (error, stackTrace) {
          debugPrint('[셋리스트 저장] 저장 실패: $error');
          debugPrintStack(stackTrace: stackTrace);
          failures.add('$error');
        }
      }

      if (failures.isNotEmpty && gallerySaved == 0 && shared == 0) {
        _notify('셋리스트 저장에 실패했습니다: ${failures.first}');
      } else {
        _notify('${widget.performance.title} 공연의 셋리스트를 저장했습니다.');
      }
    } catch (error, stackTrace) {
      debugPrint('[셋리스트 저장] 처리 오류: $error');
      debugPrintStack(stackTrace: stackTrace);
      _notify('셋리스트 저장에 실패했습니다: $error');
    } finally {
      removeLoading();
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) {
          final foreground = context.colors.onSurface;
          return Scaffold(
            backgroundColor: context.colors.surface,
            appBar: AppBar(
              backgroundColor: context.colors.surface,
              foregroundColor: foreground,
              scrolledUnderElevation: 0,
              leading: IconButton(
                tooltip: '뒤로가기',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: SvgPicture.asset(
                  'assets/icons/appbar/back.svg',
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
                ),
              ),
              actions: [
                IconButton(
                  tooltip: '초대장 링크 공유',
                  onPressed: () => sharePerformanceLink(
                    context,
                    publicId: widget.performance.performancePublicId,
                    title: widget.performance.title,
                    invitation: true,
                  ),
                  icon: SvgPicture.asset(
                    'assets/icons/performance/link.svg',
                    width: 22,
                    height: 22,
                    colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
                  ),
                ),
                const SizedBox(width: AppSpacing.x8),
              ],
            ),
            body: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _heroHeight = (constraints.maxHeight - _arrowHeight).clamp(
                    0.0,
                    constraints.maxHeight,
                  );
                  return CustomScrollView(
                    controller: _scrollController,
                    physics: _isOnLastTicket
                        ? const ClampingScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: _heroHeight,
                          child: PerformanceInvitationHero(
                            performance: widget.performance,
                            entrance: _entrance,
                            hint: _hint,
                            onTicketChanged: _onTicketChanged,
                          ),
                        ),
                      ),
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: PerformanceInvitationArrowDelegate(
                          child: PerformanceInvitationScrollArrow(
                            entrance: _entrance,
                            hint: _hint,
                            pointsDown:
                                _isOnLastTicket && !_isLowerSectionVisible,
                            onPressed: _toggleScroll,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.x16,
                            bottom: AppSpacing.x40,
                          ),
                          child: PerformanceInvitationActions(
                            onSaveInvitation: _saveInvitationImage,
                            onSaveSetlist: _shareSetlist,
                            onViewDetails: () =>
                                Navigator.of(context).maybePop(),
                            hasSetlist: _hasSetlist && !_isSharing,
                          ),
                        ),
                      ),
                      if (_hasSetlist) ...[
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: PerformanceSetlistHeaderDelegate(
                            child: PerformanceSetlistHeader(
                              teams: _teams,
                              selectedIndex: _selectedTeamIndex,
                              onTeamSelected: (index) {
                                unawaited(_stopSongPreview());
                                setState(() {
                                  _selectedTeamIndex = index;
                                  _showAllSongs = false;
                                });
                              },
                            ),
                          ),
                        ),
                        if (_selectedSongs.isEmpty)
                          const SliverToBoxAdapter(
                            child: PerformanceSetlistEmpty(),
                          )
                        else
                          SliverList.builder(
                            itemCount: _visibleSongCount,
                            itemBuilder: (context, index) =>
                                PerformanceSetlistSongItem(
                                  number: index + 1,
                                  song: _selectedSongs[index],
                                  isPlaying:
                                      _playingSongIndex == index &&
                                      _isPlaying &&
                                      !_isLoadingPreview,
                                  onTogglePlay: () => unawaited(
                                    _toggleSongPreview(
                                      index,
                                      _selectedSongs[index],
                                    ),
                                  ),
                                ),
                          ),
                        if (_selectedSongs.length > 10)
                          SliverToBoxAdapter(
                            child: PerformanceSetlistExpandButton(
                              expanded: _showAllSongs,
                              onPressed: () => setState(
                                () => _showAllSongs = !_showAllSongs,
                              ),
                            ),
                          ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppSpacing.x20),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
