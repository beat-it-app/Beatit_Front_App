import 'package:beatit_front_app/src/core/extensions/app_theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 첫 화면에서는 맨 아래에 보이고, 스크롤하면 앱바 바로 밑에 붙는 화살표.
/// SVG의 기본 방향은 위쪽이다. [pointsDown]이면 180° 회전해 아래를 가리킨다.
/// [hint]가 1에 가까울수록 위로 올라가며 어두워진다(웹 초대장의 arrow-hint와 동일).
class PerformanceInvitationScrollArrow extends StatelessWidget {
  const PerformanceInvitationScrollArrow({
    super.key,
    required this.entrance,
    required this.hint,
    required this.pointsDown,
    required this.onPressed,
  });

  final Animation<double> entrance;
  final Animation<double> hint;
  final bool pointsDown;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final hintRise = (MediaQuery.sizeOf(context).height * 0.035).clamp(
      16.0,
      30.0,
    );
    return ColoredBox(
      color: context.colors.surface,
      child: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([entrance, hint]),
          builder: (context, child) {
            final progress = entrance.value;
            // 어두운 배경 위의 흰 화살표이므로 투명도로 어두워지는 효과를 낸다.
            return Opacity(
              opacity: progress * (1 - 0.55 * hint.value),
              child: Transform.translate(
                offset: Offset(0, (1 - progress) * 56 - hint.value * hintRise),
                child: child,
              ),
            );
          },
          child: Semantics(
            button: true,
            label: pointsDown ? '셋리스트로 내려가기' : '초대장 맨 위로 이동',
            child: IconButton(
              tooltip: pointsDown ? '공연 셋리스트 보기' : '초대장 맨 위로',
              onPressed: onPressed,
              icon: AnimatedRotation(
                turns: pointsDown ? 0.5 : 0,
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeInOutCubic,
                child: SvgPicture.asset(
                  'assets/icons/performance/arrows.svg',
                  width: 36,
                  height: 36,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PerformanceInvitationArrowDelegate
    extends SliverPersistentHeaderDelegate {
  const PerformanceInvitationArrowDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 80;

  @override
  double get maxExtent => 80;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  @override
  bool shouldRebuild(
    covariant PerformanceInvitationArrowDelegate oldDelegate,
  ) => oldDelegate.child != child;
}
