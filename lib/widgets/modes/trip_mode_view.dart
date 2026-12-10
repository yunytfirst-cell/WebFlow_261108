import 'package:flutter/material.dart';
import '../../trip_url/trip_url_window.dart';
import 'trip_window.dart';

/// Trip 모드 (2026-12-07): 가운데에 비행기 창문(TripWindow)만 둔다.
/// 창문을 누르면 카운트가 오른다. 'CLICK TO COUNT' 문구와 사운드·리셋 아이콘은
/// 사용자 지시로 뺐다(v1.14.1). 창문은 비율을 지키며 남는 공간을 가득 채운다.
class TripModeView extends StatelessWidget {
  /// 차례로 이어서 재생할 영상 경로들 (v1.17.0)
  final List<String> videoPaths;

  /// URL 모드 주소들 (v1.18.0). 비어 있지 않으면 파일 대신 lib/trip_url/ TripUrlWindow로 재생
  final List<String> urls;
  final int reloadToken;
  final bool playing;
  final int restartToken;
  final VoidCallback onIncrement;
  final double opacity;

  /// URL 모드 유리 버튼(AD) 보이기. 집중모드 화면 위로 나오지 않게 main이 끈다 (v1.18.4)
  final bool showDock;

  const TripModeView({
    super.key,
    required this.videoPaths,
    this.urls = const [],
    this.reloadToken = 0,
    this.playing = true,
    this.restartToken = 0,
    required this.onIncrement,
    this.opacity = 1.0,
    this.showDock = true,
  });

  /// 남는 공간에서 창문이 차지하는 최대 비율 (가로·세로 각각).
  static const double fillRatio = 0.95;

  /// 창문 폭: 가로 한계와 (세로 한계 × 창 비율) 중 작은 값.
  static double windowWidthFor(Size space) {
    final byWidth = space.width * fillRatio;
    final byHeight = space.height * fillRatio * TripWindow.aspectRatio;
    return byWidth < byHeight ? byWidth : byHeight;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Opacity(
          opacity: opacity,
          child: Center(
            // URL 창은 액자 밖으로 펼치는 유리 버튼이 있어 누름을 안에서 받는다(바깥 GestureDetector는 크기 밖 누름을 버림)
            child: urls.isNotEmpty
                ? TripUrlWindow(
                    urls: urls,
                    playing: playing,
                    showDock: showDock,
                    onTap: onIncrement,
                    width: windowWidthFor(constraints.biggest),
                  )
                : GestureDetector(
                    onTap: onIncrement,
                    child: TripWindow(
                      videoPaths: videoPaths,
                      reloadToken: reloadToken,
                      playing: playing,
                      restartToken: restartToken,
                      width: windowWidthFor(constraints.biggest),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
