import 'dart:io';

import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:beatit_front_app/src/domain/cloud/provider/cloud_download_provider.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/cloud_preview_background.dart';
import 'package:beatit_front_app/src/domain/cloud/widget/select_float_button.dart';
import 'package:flutter_svg/flutter_svg.dart';

class PicturePreviewPage extends ConsumerStatefulWidget {
  const PicturePreviewPage({
    super.key,
    required this.imageUrls,
    this.initialIndex = 0,
    this.showControls = true,
  }) : assert(
         imageUrls.length == 0 ||
             (initialIndex >= 0 && initialIndex < imageUrls.length),
       );

  final List<String> imageUrls;
  final int initialIndex;

  /// false면 다운로드 버튼과 페이지 표시를 숨기고 사진과 닫기 버튼만 보여준다.
  final bool showControls;

  /// 프로필 사진 한 장을 크게 보여준다. 앱에 포함된 기본 이미지도 사용할 수 있다.
  static Future<void> openProfile(BuildContext context, String imageSource) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            PicturePreviewPage(imageUrls: [imageSource], showControls: false),
      ),
    );
  }

  @override
  ConsumerState<PicturePreviewPage> createState() => _PicturePreviewPageState();
}

class _PicturePreviewPageState extends ConsumerState<PicturePreviewPage> {
  late final PageController _pageController;
  late int _currentIndex;
  bool _isDownloading = false;

  bool get _canDownloadCurrent {
    if (widget.imageUrls.isEmpty) return false;
    final uri = Uri.tryParse(widget.imageUrls[_currentIndex]);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  Future<void> _downloadCurrentImage() async {
    if (_isDownloading || !_canDownloadCurrent) return;
    if (ref.read(cloudDownloadProvider).isDownloading) {
      _showResult('다른 파일을 다운로드하고 있습니다.');
      return;
    }
    final url = widget.imageUrls[_currentIndex];
    final uri = Uri.parse(url);
    final fileName =
        uri.pathSegments.isNotEmpty && uri.pathSegments.last.trim().isNotEmpty
        ? uri.pathSegments.last
        : 'photo_${_currentIndex + 1}.jpg';
    setState(() => _isDownloading = true);
    try {
      final success = await ref
          .read(cloudDownloadProvider.notifier)
          .downloadFiles([
            CloudDownloadRequest(
              itemId: _currentIndex,
              fileName: fileName,
              fileUrl: url,
              mimeType: switch (fileName.split('.').last.toLowerCase()) {
                'png' => 'image/png',
                'webp' => 'image/webp',
                'gif' => 'image/gif',
                'heic' => 'image/heic',
                _ => 'image/jpeg',
              },
            ),
          ]);
      if (!mounted) return;
      final downloadState = ref.read(cloudDownloadProvider);
      _showResult(
        success
            ? downloadState.successMessage ?? '이미지 저장이 완료되었습니다.'
            : downloadState.errorMessage ?? '사진을 저장하지 못했습니다.',
      );
    } catch (_) {
      if (mounted) _showResult('사진 저장 중 오류가 발생했습니다.');
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  void _showResult(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void initState() {
    super.initState();

    _currentIndex = widget.imageUrls.isEmpty ? 0 : widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void didUpdateWidget(covariant PicturePreviewPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.imageUrls.isEmpty) {
      if (_currentIndex != 0) {
        setState(() {
          _currentIndex = 0;
        });
      }
      return;
    }

    if (_currentIndex >= widget.imageUrls.length) {
      final newIndex = widget.imageUrls.length - 1;

      setState(() {
        _currentIndex = newIndex;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients) {
          _pageController.jumpToPage(newIndex);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handlePageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = widget.imageUrls.length;
    final currentNumber = totalCount == 0 ? 0 : _currentIndex + 1;

    // 처음에는 사진이 하단 버튼·페이지 표시를 피해 보이도록 비워두는 높이입니다.
    final bottomInset = widget.showControls
        ? (_canDownloadCurrent ? 66.0 + AppSpacing.x12 : 0.0) +
              28.0 +
              AppSpacing.x20
        : 0.0;

    return Scaffold(
      body: CloudPreviewBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildCloseButton(context),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    widget.imageUrls.isEmpty
                        ? _buildEmptyState(context)
                        : PageView.builder(
                            controller: _pageController,
                            itemCount: totalCount,
                            onPageChanged: _handlePageChanged,
                            itemBuilder: (context, index) {
                              return _buildImage(
                                context,
                                widget.imageUrls[index],
                                bottomInset: bottomInset,
                              );
                            },
                          ),
                    // 버튼 영역은 배경 없이 사진 위에 겹쳐 둡니다.
                    if (widget.showControls)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_canDownloadCurrent)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    left: AppSpacing.x16,
                                    bottom: AppSpacing.x12,
                                  ),
                                  child: IgnorePointer(
                                    ignoring: _isDownloading,
                                    child: CloudSelectionFloatingBar(
                                      showDelete: false,
                                      showMove: false,
                                      showDownload: true,
                                      isDownloadEnabled: !_isDownloading,
                                      onDeletePressed: () {},
                                      onMovePressed: () {},
                                      onDownloadPressed: _downloadCurrentImage,
                                    ),
                                  ),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.x20,
                              ),
                              child: _buildPageIndicator(
                                context,
                                currentNumber: currentNumber,
                                totalCount: totalCount,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCloseButton(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.x16),
        child: Semantics(
          button: true,
          label: '이전 화면으로 이동',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).maybePop(),
            child: SizedBox(
              width: 32,
              height: 54,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/etc/delete.svg',
                  width: 24,
                  height: 24,
                  colorFilter: ColorFilter.mode(
                    !isDark ? AppColor.gray1 : AppColor.white,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImage(
    BuildContext context,
    String imageSource, {
    required double bottomInset,
  }) {
    final uri = Uri.tryParse(imageSource);
    final isRemote =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    final isFileUri = uri != null && uri.scheme == 'file';
    final isAsset = imageSource.startsWith('assets/');

    // PageView의 실제 가용 높이 안에 원본 비율을 유지해 배치합니다.
    // 세로로 긴 사진도 아래 페이지 표시 영역을 침범하지 않습니다.
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        final image = isRemote
            ? Image.network(
                imageSource,
                width: width,
                height: height,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes == null
                          ? null
                          : loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!,
                    ),
                  );
                },
                errorBuilder: _buildImageError,
              )
            : isAsset
            ? Image.asset(
                imageSource,
                width: width,
                height: height,
                fit: BoxFit.contain,
              )
            : Image.file(
                File(isFileUri ? uri.toFilePath() : imageSource),
                width: width,
                height: height,
                fit: BoxFit.contain,
                errorBuilder: _buildImageError,
              );

        return InteractiveViewer(
          minScale: 1.0,
          maxScale: 5.0,
          child: SizedBox(
            width: width,
            height: height,
            // 여백을 확대 대상 안쪽에 두어, 확대하면 버튼 아래까지 보입니다.
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: image,
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    return Center(
      child: Icon(
        Icons.broken_image_outlined,
        size: 48,
        color: context.grays.gray5,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        size: 48,
        color: context.grays.gray5,
      ),
    );
  }

  Widget _buildPageIndicator(
    BuildContext context, {
    required int currentNumber,
    required int totalCount,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x12,
        vertical: AppSpacing.x4,
      ),
      decoration: BoxDecoration(
        color: !isDark ? Colors.transparent : AppColor.gray1,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: context.grays.gray4, width: 1),
      ),
      child: Text(
        '$currentNumber/$totalCount',
        style: FontStyles.reg12.copyWith(
          color: !isDark ? AppColor.gray1 : AppColor.white,
        ),
      ),
    );
  }
}
