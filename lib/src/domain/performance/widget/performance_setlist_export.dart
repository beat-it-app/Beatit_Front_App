import 'package:beatit_front_app/src/core/theme/app_colors.dart';
import 'package:beatit_front_app/src/core/theme/app_fonts.dart';
import 'package:beatit_front_app/src/core/theme/app_radius.dart';
import 'package:beatit_front_app/src/domain/performance/model/performance_invitation_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 팀별 PNG 저장을 위한 렌더링 전용 위젯 (SET LIST 디자인).
///
/// 화면에서 보이는 10곡 제한과 관계없이 전달된 songs 전체를 렌더링한다.
/// 아주 긴 목록은 [PerformanceSetlistImageExporter]가 여러 조각으로 나눠
/// 캡처 후 하나의 세로 이미지로 이어 붙인다.
class PerformanceSetlistExport extends StatelessWidget {
  const PerformanceSetlistExport({
    super.key,
    required this.team,
    this.songs,
    this.startIndex = 0,
    this.showHeading = true,
    this.showBottomSpace = true,
  });

  final PerformanceSetlistTeam team;
  final List<PerformanceSetlistSong>? songs;
  final int startIndex;
  final bool showHeading;

  /// 마지막 조각에서만 목록 아래 여백을 그린다.
  final bool showBottomSpace;

  /// 가로폭을 알 수 없을 때 쓰는 기본 이미지 너비.
  static const double imageWidth = 380;

  /// 우상단 로고 에셋. 캡처 전에 precache 한다.
  static const String logoAssetPath = 'assets/images/beat_it_app_icon.png';

  /// 곡 블럭 너비 : 양옆 여백의 합 = 300 : 80.
  static const double _blockRatio = 300;
  static const double _sideRatio = 80;

  /// 곡 블럭 사이 간격.
  static const double songGap = 8;

  /// 이미지 가로폭 기준 한쪽 여백.
  static double sidePaddingFor(double width) =>
      width * (_sideRatio / 2) / (_blockRatio + _sideRatio);

  @override
  Widget build(BuildContext context) {
    final exportSongs = songs ?? team.musics;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : imageWidth;
        final sidePadding = sidePaddingFor(width);

        return SizedBox(
          width: width,
          child: ColoredBox(
            color: AppColor.black,
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sidePadding),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showHeading) ...[
                        const SizedBox(height: 44),
                        Text(
                          'SET LIST',
                          textAlign: TextAlign.center,
                          style: FontStyles.med12.copyWith(
                            color: AppColor.beatOrange1,
                          ),
                        ),
                        const SizedBox(height: 13),
                        Text(
                          team.teamName,
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: FontStyles.bold26.copyWith(
                            color: AppColor.white,
                          ),
                        ),
                        const SizedBox(height: 26),
                      ],
                      if (exportSongs.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Text(
                            '등록된 곡이 없습니다.',
                            textAlign: TextAlign.center,
                            style: FontStyles.reg14.copyWith(
                              color: AppColor.gray5,
                            ),
                          ),
                        ),
                      for (var i = 0; i < exportSongs.length; i++)
                        Padding(
                          padding: EdgeInsets.only(
                            top: startIndex + i == 0 ? 0 : songGap,
                          ),
                          child: _ExportSongBlock(
                            number: startIndex + i + 1,
                            song: exportSongs[i],
                          ),
                        ),
                      if (showBottomSpace) const SizedBox(height: 40),
                    ],
                  ),
                ),
                if (showHeading)
                  Positioned(
                    top: 28,
                    right: 32,
                    child: Image.asset(logoAssetPath, width: 20, height: 20),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ExportSongBlock extends StatelessWidget {
  const _ExportSongBlock({required this.number, required this.song});

  final int number;
  final PerformanceSetlistSong song;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColor.grayBackground,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            child: Text(
              '$number',
              style: FontStyles.med14.copyWith(
                color: AppColor.white,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColor.beatOrange1,
            ),
            alignment: Alignment.center,
            child: Padding(
              padding: const EdgeInsets.only(left: 2),
              child: SvgPicture.asset(
                'assets/icons/cloud/play.svg',
                width: 10,
                height: 10,
                colorFilter: const ColorFilter.mode(
                  AppColor.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  song.musicTitle,
                  softWrap: true,
                  style: FontStyles.semi18.copyWith(
                    color: AppColor.white,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  song.musicArtist,
                  softWrap: true,
                  style: FontStyles.med14.copyWith(
                    color: AppColor.gray5,
                    fontSize: 15,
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
