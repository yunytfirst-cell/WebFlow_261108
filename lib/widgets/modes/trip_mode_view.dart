import 'package:flutter/material.dart';
import 'trip_window.dart';

/// Trip 모드 (2026-12-07): 가운데에 비행기 창문(TripWindow)만 둔다.
/// 창문을 누르면 카운트가 오른다. 'CLICK TO COUNT' 문구와 사운드·리셋 아이콘은
/// 사용자 지시로 뺐다(v1.14.1). 창문은 비율을 지키며 남는 공간을 가득 채운다.
class TripModeView extends StatelessWidget {
  final String videoPath;
  final int reloadToken;
  final bool playing;
  final int restartToken;
  final VoidCallback onIncrement;
  final double opacity;

  const TripModeView({
    super.key,
    required this.videoPath,
    this.reloadToken = 0,
    this.playing = true,
    this.restartToken = 0,
    required this.onIncrement,
    this.opacity = 1.0,
  });

  /// 남는 공간에서 창문이 차지하는 최대 비율 (가로·세로 각각).
  static const double fillRatio = 0.95;

  /// 창문 폭: 가로 한계와 (세로 한계 × 창 비율) 중 작은 값.
  static double windowWidthFor(Size space) {
    final byWidth = space.width * fillRatio;
    final byHeight = space.height * fillRatio * TripWindow.aspectRatio;
    return byWidth < byHeight ? byWidth : byHeight;
  }

  /// 세로로 더 늘릴 수 있는 최대 배율 (원래 비율 높이 대비). v1.16.1 사용자 지시
  /// "액자를 위·아래로 더 늘려라" + 선택 "세로로만 늘림": 폭은 그대로, 남는 세로를 채운다.
  static const double maxStretch = 1.5;

  /// 창문 높이: 남는 세로 × fillRatio, 단 원래 비율 높이의 maxStretch배까지.
  static double windowHeightFor(Size space) {
    final natural = windowWidthFor(space) / TripWindow.aspectRatio;
    final byHeight = space.height * fillRatio;
    final cap = natural * maxStretch;
    if (byHeight < natural) return natural;
    return byHeight < cap ? byHeight : cap;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Opacity(
          opacity: opacity,
          child: Center(
            child: GestureDetector(
              onTap: onIncrement,
              child: TripWindow(
                videoPath: videoPath,
                reloadToken: reloadToken,
                playing: playing,
                restartToken: restartToken,
                width: windowWidthFor(constraints.biggest),
                height: windowHeightFor(constraints.biggest),
              ),
            ),
          ),
        );
      },
    );
  }
}
