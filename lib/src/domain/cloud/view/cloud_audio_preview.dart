import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:beatit_front_app/src/domain/cloud/view/cloud_file_preview.dart';
import 'package:beatit_front_app/src/core/widgets/media/app_audio_waveform.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/cloud_file_appbar.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/bottomsheet/cloud_file_bottomsheet.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/cloud_item_widget.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/cloud_preview_background.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/cloud_media_preview_layout.dart';
import 'package:beatit_front_app/src/core/widgets/media/app_media_playback_controls.dart';
import 'package:beatit_front_app/src/core/widgets/media/app_playback_time_labels.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/select_float_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_waveform/just_waveform.dart';

class _CloudWaveformCacheFiles {
  const _CloudWaveformCacheFiles({required this.audio, required this.waveform});

  final File audio;
  final File waveform;
}

enum _AudioLoadState { loading, ready, error }

enum _AudioRepeatMode { off, whole, selection }

class CloudAudioPreview extends StatefulWidget {
  const CloudAudioPreview({
    super.key,
    this.folderName = '',
    required this.files,
    this.onDeletePressed,
    this.onMovePressed,
    this.onDownloadPressed,
    this.onOpenExternalPressed,
    this.canManage = true,
    this.useResponsiveLayout = false,
    this.initialIndex = 0,
    this.requestHeaders,
    this.onFileSelected,
  }) : assert(files.length > 0, 'files에는 하나 이상의 파일이 필요합니다.'),
       assert(
         initialIndex >= 0 && initialIndex < files.length,
         'initialIndex가 files 범위를 벗어났습니다.',
       );

  final String folderName;
  final List<CloudFilePreviewItem> files;
  final int initialIndex;
  final Map<String, String>? requestHeaders;

  final ValueChanged<CloudFilePreviewItem>? onDeletePressed;
  final ValueChanged<CloudFilePreviewItem>? onMovePressed;
  final ValueChanged<CloudFilePreviewItem>? onDownloadPressed;
  final ValueChanged<CloudFilePreviewItem>? onOpenExternalPressed;
  final bool canManage;

  /// 팀 클라우드에서만 새 QA 레이아웃을 활성화합니다.
  final bool useResponsiveLayout;

  /// 음원 외 파일을 선택했을 때 해당 Preview 화면으로 전환하는 진입점이다.
  final ValueChanged<CloudFilePreviewItem>? onFileSelected;

  @override
  State<CloudAudioPreview> createState() => _CloudAudioPreviewState();
}

class _CloudAudioPreviewState extends State<CloudAudioPreview> {
  final AudioPlayer _player = AudioPlayer();

  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<WaveformProgress>? _waveformSubscription;

  HttpClient? _waveformHttpClient;

  late int _currentIndex;

  _AudioLoadState _loadState = _AudioLoadState.loading;
  _AudioRepeatMode _repeatMode = _AudioRepeatMode.whole;

  Duration _sourceDuration = Duration.zero;
  Duration _playerPosition = Duration.zero;
  Duration _clipStart = Duration.zero;
  Duration _selectionStart = Duration.zero;
  Duration _selectionEnd = Duration.zero;

  Waveform? _waveform;
  double _waveformProgress = 0.0;
  bool _waveformFailed = false;

  bool _isPlaying = false;
  bool _wasPlayingBeforeScrub = false;
  bool _isSelectionMode = false;
  bool _isClipApplied = false;

  int _loadRequestId = 0;

  CloudFilePreviewItem get _currentFile => widget.files[_currentIndex];

  Duration get _displayPosition {
    final absolutePosition = _isClipApplied
        ? _clipStart + _playerPosition
        : _playerPosition;

    return _clampDuration(absolutePosition, Duration.zero, _sourceDuration);
  }

  bool get _isRepeatEnabled {
    if (_isSelectionMode) {
      return _repeatMode == _AudioRepeatMode.selection;
    }
    return _repeatMode == _AudioRepeatMode.whole;
  }

  @override
  void initState() {
    super.initState();

    _currentIndex = widget.initialIndex;
    _bindPlayerStreams();
    unawaited(_loadCurrentFile());
  }

  void _bindPlayerStreams() {
    _positionSubscription = _player.positionStream.listen((position) {
      if (!mounted) return;
      setState(() => _playerPosition = position);
    });

    _playerStateSubscription = _player.playerStateStream.listen((state) {
      if (!mounted) return;

      setState(() {
        _isPlaying =
            state.playing && state.processingState != ProcessingState.completed;
      });

      if (state.processingState == ProcessingState.completed &&
          _repeatMode == _AudioRepeatMode.off) {
        unawaited(_resetAfterCompletion());
      }
    });
  }

  Future<void> _resetAfterCompletion() async {
    await _player.pause();
    await _player.seek(Duration.zero);
  }

  Future<void> _showFileList() async {
    if (widget.files.length <= 1) return;

    final selectedIndex = await showCloudPreviewFileListBottomSheet(
      context: context,
      folderName: widget.folderName,
      itemCount: widget.files.length,
      itemBuilder: (sheetContext, index) {
        final file = widget.files[index];

        return CloudItemWidget(
          itemType: file.type.cloudItemType,
          fileName: file.name,
          fileSize: file.sizeLabel,
          uploadedAt: file.uploadedAt,
          uploaderName: file.uploaderName,
          isSelected: index == _currentIndex,
          showMoreMenu: false,
          onTap: () => Navigator.of(sheetContext).pop(index),
        );
      },
    );

    if (!mounted || selectedIndex == null || selectedIndex == _currentIndex) {
      return;
    }

    final selectedFile = widget.files[selectedIndex];

    if (selectedFile.type != CloudPreviewFileType.audio ||
        selectedFile.previewUri == null) {
      widget.onFileSelected?.call(selectedFile);
      return;
    }

    setState(() => _currentIndex = selectedIndex);
    await _loadCurrentFile();
  }

  Future<void> _loadCurrentFile() async {
    final requestId = ++_loadRequestId;
    final previewUri = _currentFile.previewUri;

    await _cancelWaveformWork();
    await _player.stop();

    if (!mounted || requestId != _loadRequestId) return;

    setState(() {
      _loadState = _AudioLoadState.loading;
      _repeatMode = _AudioRepeatMode.whole;
      _sourceDuration = Duration.zero;
      _playerPosition = Duration.zero;
      _clipStart = Duration.zero;
      _selectionStart = Duration.zero;
      _selectionEnd = Duration.zero;
      _waveform = null;
      _waveformProgress = 0.0;
      _waveformFailed = false;
      _isSelectionMode = false;
      _isClipApplied = false;
    });

    if (previewUri == null) {
      _setLoadError(requestId);
      return;
    }

    try {
      await _player.setLoopMode(LoopMode.one);

      final duration = previewUri.scheme == 'file'
          ? await _player.setFilePath(previewUri.toFilePath())
          : await _player.setUrl(
              previewUri.toString(),
              headers: widget.requestHeaders,
            );

      if (!mounted || requestId != _loadRequestId) return;

      final resolvedDuration = duration ?? _player.duration ?? Duration.zero;

      setState(() {
        _sourceDuration = resolvedDuration;
        _selectionEnd = resolvedDuration;
        _loadState = _AudioLoadState.ready;
      });

      // 재생은 URL을 바로 사용하고, 파형 추출용 파일만 별도로 임시 저장한다.
      unawaited(_prepareWaveform(previewUri, requestId));
    } catch (error, stackTrace) {
      debugPrint('[CloudAudioPreview] audio load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      _setLoadError(requestId);
    }
  }

  void _setLoadError(int requestId) {
    if (!mounted || requestId != _loadRequestId) return;

    setState(() {
      _loadState = _AudioLoadState.error;
      _isPlaying = false;
    });
  }

  Future<void> _prepareWaveform(Uri uri, int requestId) async {
    try {
      final cacheFiles = await _waveformCacheFiles(uri);

      // 이미 한 번 생성한 파형은 다시 음원을 다운로드하거나 디코딩하지 않는다.
      if (await cacheFiles.waveform.exists()) {
        try {
          final cachedWaveform = await JustWaveform.parse(cacheFiles.waveform);
          if (!mounted || requestId != _loadRequestId) return;

          setState(() {
            _waveform = cachedWaveform;
            _waveformProgress = 1.0;
            _waveformFailed = false;
          });
          return;
        } catch (error) {
          debugPrint(
            '[CloudAudioPreview] cached waveform parse failed: $error',
          );
          try {
            await cacheFiles.waveform.delete();
          } catch (_) {}
        }
      }

      final audioFile = await _waveformInputFile(
        uri,
        requestId,
        cacheFiles.audio,
      );

      if (audioFile == null || !mounted || requestId != _loadRequestId) {
        return;
      }

      if (mounted && requestId == _loadRequestId) {
        setState(() {
          // 로컬/캐시 음원 준비가 끝난 시점을 전체 과정의 35%로 본다.
          _waveformProgress = math.max(_waveformProgress, 0.35);
        });
      }

      final temporaryWaveform = File('${cacheFiles.waveform.path}.part');
      if (await temporaryWaveform.exists()) {
        try {
          await temporaryWaveform.delete();
        } catch (_) {}
      }

      await _waveformSubscription?.cancel();

      final pixelsPerSecond = _waveformPixelsPerSecond(_sourceDuration);

      _waveformSubscription =
          JustWaveform.extract(
            audioInFile: audioFile,
            waveOutFile: temporaryWaveform,
            // 1시간 이상의 음원에 높은 해상도 파형은 UI에 불필요하다.
            // 길이가 길수록 coarse waveform을 사용해 파일 크기/추출 후처리를 줄인다.
            zoom: WaveformZoom.pixelsPerSecond(pixelsPerSecond),
          ).listen(
            (progress) {
              if (!mounted || requestId != _loadRequestId) return;

              final extractionProgress = progress.progress.clamp(0.0, 1.0);
              final completedWaveform = progress.waveform;

              setState(() {
                _waveformProgress = 0.35 + (extractionProgress * 0.65);
                _waveform = completedWaveform ?? _waveform;
                if (completedWaveform != null) {
                  _waveformFailed = false;
                }
              });

              if (completedWaveform != null) {
                unawaited(
                  _commitWaveformCache(temporaryWaveform, cacheFiles.waveform),
                );
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              debugPrint('[CloudAudioPreview] waveform extract failed: $error');
              debugPrintStack(stackTrace: stackTrace);

              if (!mounted || requestId != _loadRequestId) return;
              setState(() {
                _waveformProgress = 1.0;
                _waveformFailed = true;
              });
            },
          );
    } catch (error, stackTrace) {
      debugPrint('[CloudAudioPreview] waveform prepare failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted || requestId != _loadRequestId) return;
      setState(() {
        _waveformProgress = 1.0;
        _waveformFailed = true;
      });
    }
  }

  Future<_CloudWaveformCacheFiles> _waveformCacheFiles(Uri uri) async {
    final directory = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}beatit_cloud_waveform_cache',
    );
    await directory.create(recursive: true);

    final itemId = _currentFile.itemId;
    final cacheKey = itemId != null
        ? 'item_$itemId'
        : 'uri_${_stableCacheHash(uri.toString())}';

    final extension = _fileExtension(uri.path);

    final files = _CloudWaveformCacheFiles(
      audio: File(
        '${directory.path}${Platform.pathSeparator}$cacheKey$extension',
      ),
      waveform: File(
        '${directory.path}${Platform.pathSeparator}$cacheKey.wave',
      ),
    );

    unawaited(_pruneWaveformCache(directory, keepPrefix: cacheKey));

    return files;
  }

  Future<void> _pruneWaveformCache(
    Directory directory, {
    required String keepPrefix,
  }) async {
    const maxCacheBytes = 512 * 1024 * 1024;

    try {
      final entries = await directory
          .list()
          .where((entity) => entity is File)
          .cast<File>()
          .toList();

      final infos = <({File file, int length, DateTime modified})>[];
      var totalBytes = 0;

      for (final file in entries) {
        try {
          final stat = await file.stat();
          totalBytes += stat.size;
          infos.add((file: file, length: stat.size, modified: stat.modified));
        } catch (_) {}
      }

      if (totalBytes <= maxCacheBytes) return;

      infos.sort((a, b) => a.modified.compareTo(b.modified));

      for (final info in infos) {
        if (totalBytes <= maxCacheBytes) break;

        final name = info.file.uri.pathSegments.isEmpty
            ? ''
            : info.file.uri.pathSegments.last;

        if (name.startsWith(keepPrefix)) continue;

        try {
          await info.file.delete();
          totalBytes -= info.length;
        } catch (_) {}
      }
    } catch (error) {
      debugPrint('[CloudAudioPreview] waveform cache prune failed: $error');
    }
  }

  Future<File?> _waveformInputFile(
    Uri uri,
    int requestId,
    File cacheFile,
  ) async {
    if (uri.scheme == 'file') {
      return File.fromUri(uri);
    }

    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return null;
    }

    // 같은 기기에서 한 번 받은 음원은 다시 89MB 전체를 다운로드하지 않는다.
    if (await cacheFile.exists() && await cacheFile.length() > 0) {
      if (mounted && requestId == _loadRequestId) {
        setState(() {
          _waveformProgress = math.max(_waveformProgress, 0.35);
        });
      }
      return cacheFile;
    }

    final partialFile = File('${cacheFile.path}.part');
    if (await partialFile.exists()) {
      try {
        await partialFile.delete();
      } catch (_) {}
    }

    final client = HttpClient();
    _waveformHttpClient = client;

    try {
      final request = await client.getUrl(uri);
      widget.requestHeaders?.forEach((key, value) {
        request.headers.set(key, value);
      });

      final response = await request.close();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Waveform audio download failed: ${response.statusCode}',
          uri: uri,
        );
      }

      final sink = partialFile.openWrite();
      final totalBytes = response.contentLength;
      var receivedBytes = 0;

      try {
        await for (final chunk in response) {
          if (requestId != _loadRequestId) {
            return null;
          }

          sink.add(chunk);
          receivedBytes += chunk.length;

          if (!mounted || requestId != _loadRequestId) {
            continue;
          }

          final nextProgress = totalBytes > 0
              ? (receivedBytes / totalBytes * 0.35).clamp(0.0, 0.35)
              : math.min(0.30, _waveformProgress + 0.002);

          setState(() {
            _waveformProgress = nextProgress.toDouble();
          });
        }

        await sink.flush();
      } finally {
        await sink.close();
      }

      if (requestId != _loadRequestId) return null;

      if (await cacheFile.exists()) {
        await cacheFile.delete();
      }
      await partialFile.rename(cacheFile.path);
      return cacheFile;
    } finally {
      client.close(force: true);
      if (identical(_waveformHttpClient, client)) {
        _waveformHttpClient = null;
      }
    }
  }

  int _waveformPixelsPerSecond(Duration duration) {
    if (duration >= const Duration(minutes: 45)) return 2;
    if (duration >= const Duration(minutes: 20)) return 4;
    if (duration >= const Duration(minutes: 10)) return 6;
    return 10;
  }

  Future<void> _commitWaveformCache(
    File temporaryWaveform,
    File finalWaveform,
  ) async {
    try {
      if (!await temporaryWaveform.exists()) return;

      if (await finalWaveform.exists()) {
        await finalWaveform.delete();
      }

      await temporaryWaveform.rename(finalWaveform.path);
    } catch (error) {
      debugPrint('[CloudAudioPreview] waveform cache commit failed: $error');
    }
  }

  int _stableCacheHash(String value) {
    // Dart String.hashCode는 실행 간 안정성을 계약하지 않으므로
    // 캐시 파일명에는 단순 FNV-1a 32bit를 사용한다.
    var hash = 0x811C9DC5;
    for (final codeUnit in value.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  String _fileExtension(String path) {
    final slash = path.lastIndexOf('/');
    final dot = path.lastIndexOf('.');

    if (dot <= slash || dot == path.length - 1) return '.audio';

    final extension = path.substring(dot);
    return extension.length <= 8 ? extension : '.audio';
  }

  Future<void> _togglePlayPause() async {
    if (_loadState != _AudioLoadState.ready ||
        _sourceDuration == Duration.zero) {
      return;
    }

    if (_player.playing) {
      await _player.pause();
      return;
    }

    final playableDuration = _isClipApplied
        ? _selectionEnd - _clipStart
        : _sourceDuration;

    if (_player.position >= playableDuration) {
      await _player.seek(Duration.zero);
    }

    unawaited(_player.play());
  }

  Future<void> _toggleRepeat() async {
    if (_loadState != _AudioLoadState.ready) return;

    final nextMode = _isSelectionMode
        ? (_repeatMode == _AudioRepeatMode.selection
              ? _AudioRepeatMode.off
              : _AudioRepeatMode.selection)
        : (_repeatMode == _AudioRepeatMode.whole
              ? _AudioRepeatMode.off
              : _AudioRepeatMode.whole);

    await _player.setLoopMode(
      nextMode == _AudioRepeatMode.off ? LoopMode.off : LoopMode.one,
    );

    if (!mounted) return;
    setState(() => _repeatMode = nextMode);
  }

  Future<void> _toggleSelectionMode() async {
    if (_loadState != _AudioLoadState.ready ||
        _sourceDuration == Duration.zero) {
      return;
    }

    final wasPlaying = _player.playing;
    final absolutePosition = _displayPosition;

    await _player.pause();
    await _player.setLoopMode(LoopMode.off);

    if (_isSelectionMode) {
      final nextRepeatMode = _repeatMode == _AudioRepeatMode.off
          ? _AudioRepeatMode.off
          : _AudioRepeatMode.whole;

      await _player.setClip(start: null, end: null);
      await _player.seek(absolutePosition);
      await _player.setLoopMode(
        nextRepeatMode == _AudioRepeatMode.off ? LoopMode.off : LoopMode.one,
      );

      if (!mounted) return;
      setState(() {
        _isSelectionMode = false;
        _isClipApplied = false;
        _clipStart = Duration.zero;
        _repeatMode = nextRepeatMode;
        _playerPosition = absolutePosition;
      });
    } else {
      final sourceUs = _sourceDuration.inMicroseconds;
      const desiredSpanUs = 20 * Duration.microsecondsPerSecond;
      // Start at the current playhead and continue forward for up to 20 seconds.
      // At EOF choose the last usable segment rather than an empty clip.
      final currentUs = absolutePosition.inMicroseconds;
      final selectionStartUs = currentUs >= sourceUs
          ? math.max(0, sourceUs - desiredSpanUs).toInt()
          : currentUs;
      final selectionEndUs = math
          .min(sourceUs, selectionStartUs + desiredSpanUs)
          .toInt();
      final selectionStart = Duration(microseconds: selectionStartUs);
      final selectionEnd = Duration(microseconds: selectionEndUs);
      final clampedPosition = _clampDuration(
        absolutePosition,
        selectionStart,
        selectionEnd,
      );

      await _player.setClip(start: selectionStart, end: selectionEnd);
      await _player.seek(clampedPosition - selectionStart);
      await _player.setLoopMode(LoopMode.one);

      if (!mounted) return;
      setState(() {
        _isSelectionMode = true;
        _isClipApplied = true;
        _clipStart = selectionStart;
        _repeatMode = _AudioRepeatMode.selection;
        _selectionStart = selectionStart;
        _selectionEnd = selectionEnd;
        _playerPosition = clampedPosition - selectionStart;
      });
    }

    if (wasPlaying) unawaited(_player.play());
  }

  void _updateSelection(Duration start, Duration end) {
    if (!_isSelectionMode) return;

    setState(() {
      _selectionStart = start;
      _selectionEnd = end;
    });
  }

  Future<void> _applySelection(Duration start, Duration end) async {
    if (!_isSelectionMode || _sourceDuration == Duration.zero) return;

    final safeStart = _clampDuration(start, Duration.zero, _sourceDuration);
    final safeEnd = _clampDuration(end, safeStart, _sourceDuration);
    if (safeEnd <= safeStart) return;

    final wasPlaying = _player.playing;
    final absolutePosition = _clampDuration(
      _displayPosition,
      safeStart,
      safeEnd,
    );

    await _player.pause();
    await _player.setClip(start: safeStart, end: safeEnd);
    await _player.setLoopMode(
      _repeatMode == _AudioRepeatMode.selection ? LoopMode.one : LoopMode.off,
    );
    await _player.seek(absolutePosition - safeStart);

    if (!mounted) return;
    setState(() {
      _selectionStart = safeStart;
      _selectionEnd = safeEnd;
      _clipStart = safeStart;
      _isClipApplied = true;
      _playerPosition = absolutePosition - safeStart;
    });

    if (wasPlaying) unawaited(_player.play());
  }

  void _startScrub() {
    _wasPlayingBeforeScrub = _player.playing;
    unawaited(_player.pause());
  }

  Future<void> _resumeFromScrub(Duration target) async {
    if (_loadState != _AudioLoadState.ready) return;
    await _player.pause();
    await _seek(target);
    final resume = _wasPlayingBeforeScrub;
    _wasPlayingBeforeScrub = false;
    // 원래 정지 중이었으면 seek 이후에도 정지 상태를 유지합니다.
    if (resume && mounted && _loadState == _AudioLoadState.ready) {
      unawaited(_player.play());
    }
  }

  Future<void> _seek(Duration target) async {
    if (_loadState != _AudioLoadState.ready ||
        _sourceDuration == Duration.zero) {
      return;
    }

    final absoluteTarget = _clampDuration(
      target,
      Duration.zero,
      _sourceDuration,
    );

    if (_isClipApplied) {
      final clippedTarget = _clampDuration(
        absoluteTarget,
        _selectionStart,
        _selectionEnd,
      );
      await _player.seek(clippedTarget - _clipStart);
      return;
    }

    await _player.seek(absoluteTarget);
  }

  Duration _clampDuration(Duration value, Duration minimum, Duration maximum) {
    if (value < minimum) return minimum;
    if (value > maximum) return maximum;
    return value;
  }

  Widget _buildBody() {
    switch (_loadState) {
      case _AudioLoadState.loading:
        return const Center(child: CircularProgressIndicator());
      case _AudioLoadState.error:
        return _AudioErrorView(
          onRetry: () => unawaited(_loadCurrentFile()),
          onOpenExternal: widget.onOpenExternalPressed == null
              ? null
              : () => widget.onOpenExternalPressed!(_currentFile),
        );
      case _AudioLoadState.ready:
        return widget.useResponsiveLayout
            ? _buildPlayer()
            : Center(child: _buildPlayer());
    }
  }

  Widget _buildPlayer() {
    if (!widget.useResponsiveLayout) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x20,
          AppSpacing.x24,
          AppSpacing.x20,
          80.0,
        ),
        child: _buildPlayerContent(),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const horizontalPadding = AppSpacing.x20;
        const verticalPadding = AppSpacing.x12;
        final contentWidth = math.max(
          0.0,
          constraints.maxWidth - horizontalPadding * 2,
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(
                0.0,
                constraints.maxHeight - verticalPadding * 2,
              ),
            ),
            child: _buildPlayerContent(
              iconWidth: constraints.maxWidth * 0.48,
              availableHeight: constraints.maxHeight,
              waveformHeight: CloudMediaPreviewLayout.timelineHeight(
                contentWidth,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlayerContent({
    double? iconWidth,
    double? availableHeight,
    double waveformHeight = 60.0,
  }) {
    final responsive = availableHeight != null;
    final sectionGap = availableHeight == null
        ? AppSpacing.x30
        : (availableHeight * 0.035).clamp(12.0, 24.0).toDouble();

    return Column(
      mainAxisAlignment: responsive
          ? MainAxisAlignment.spaceEvenly
          : MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: SvgPicture.asset(
                'assets/icons/cloud/sound.svg',
                width: iconWidth ?? 200.0,
                height: responsive ? null : 170.0,
                fit: BoxFit.contain,
                colorFilter: ColorFilter.mode(AppColor.gray5, BlendMode.srcIn),
              ),
            ),
            SizedBox(height: sectionGap),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.x8,
              children: [
                Text(
                  _currentFile.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: FontStyles.semi20.copyWith(color: context.grays.gray5),
                ),
                if (_currentFile.sizeLabel?.isNotEmpty == true)
                  Text(
                    _currentFile.sizeLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: FontStyles.semi20.copyWith(
                      color: context.grays.gray5,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.x4),
            Text(
              _currentFile.uploadedAt,
              style: FontStyles.med16.copyWith(color: context.grays.gray6),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.only(
            top: responsive ? AppSpacing.x16 : AppSpacing.x70,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppMediaPlaybackControls(
                mediaLabel: '음원',
                isPlaying: _isPlaying,
                isRepeatEnabled: _isRepeatEnabled,
                isSelectionMode: _isSelectionMode,
                onToggleRepeat: () => unawaited(_toggleRepeat()),
                onTogglePlay: () => unawaited(_togglePlayPause()),
                onToggleSelection: () => unawaited(_toggleSelectionMode()),
              ),
              SizedBox(height: sectionGap),
              AppPlaybackTimeLabels(
                position: _displayPosition,
                duration: _sourceDuration,
                isSelectionMode: _isSelectionMode,
                selectionStart: _selectionStart,
                selectionEnd: _selectionEnd,
              ),
              if (responsive) const SizedBox(height: AppSpacing.x4),
              AppAudioWaveform(
                containerHeight: waveformHeight,
                waveform: _waveform,
                loadingProgress: _waveformProgress,
                hasError: _waveformFailed,
                duration: _sourceDuration,
                position: _displayPosition,
                isPlaying: _isPlaying,
                isSelectionMode: _isSelectionMode,
                selectionStart: _selectionStart,
                selectionEnd: _selectionEnd,
                onSeek: (position) => unawaited(_seek(position)),
                onScrubStart: _startScrub,
                onScrubEnd: _resumeFromScrub,
                onSelectionChanged: _updateSelection,
                onSelectionChangeEnd: (start, end) {
                  unawaited(_applySelection(start, end));
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _cancelWaveformWork() async {
    await _waveformSubscription?.cancel();
    _waveformSubscription = null;

    _waveformHttpClient?.close(force: true);
    _waveformHttpClient = null;
  }

  @override
  void dispose() {
    _loadRequestId += 1;
    _waveformHttpClient?.close(force: true);

    unawaited(_waveformSubscription?.cancel());
    unawaited(_positionSubscription?.cancel());
    unawaited(_playerStateSubscription?.cancel());
    unawaited(_player.dispose());

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showDelete = widget.canManage && widget.onDeletePressed != null;
    final showMove = widget.canManage && widget.onMovePressed != null;
    final showDownload = widget.onDownloadPressed != null;
    final showActions = showDelete || showMove || showDownload;
    final actions = showActions
        ? CloudSelectionFloatingBar(
            isEnabled: true,
            showDelete: showDelete,
            showMove: showMove,
            showDownload: showDownload,
            onDeletePressed: () => widget.onDeletePressed?.call(_currentFile),
            onMovePressed: () => widget.onMovePressed?.call(_currentFile),
            onDownloadPressed: showDownload
                ? () => widget.onDownloadPressed?.call(_currentFile)
                : null,
          )
        : null;

    return Scaffold(
      backgroundColor: context.grays.white,
      appBar: CloudFileAppbar(
        titleText: _currentFile.name,
        onLeadingPressed: widget.files.length > 1 ? _showFileList : null,
        onTitlePressed: widget.files.length > 1 ? _showFileList : null,
      ),
      body: CloudPreviewBackground(
        child: widget.useResponsiveLayout
            ? CloudMediaPreviewLayout(child: _buildBody(), actions: actions)
            : Stack(
                fit: StackFit.expand,
                children: [
                  _buildBody(),
                  if (showActions)
                    Positioned(
                      left: AppSpacing.x16,
                      bottom:
                          AppSpacing.x16 + MediaQuery.paddingOf(context).bottom,
                      child: actions!,
                    ),
                ],
              ),
      ),
    );
  }
}

class _AudioErrorView extends StatelessWidget {
  const _AudioErrorView({required this.onRetry, this.onOpenExternal});

  final VoidCallback onRetry;
  final VoidCallback? onOpenExternal;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '불러오지 못했습니다. 다시 시도해주세요',
              textAlign: TextAlign.center,
              style: FontStyles.med16.copyWith(color: context.grays.gray2),
            ),
            const SizedBox(height: AppSpacing.x16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.x8,
              children: [
                TextButton(
                  onPressed: onRetry,
                  child: Text(
                    '다시 시도',
                    style: FontStyles.med14.copyWith(
                      color: context.brands.beatOrange1,
                    ),
                  ),
                ),
                if (onOpenExternal != null)
                  TextButton(
                    onPressed: onOpenExternal,
                    child: const Text('외부 앱에서 열기'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
