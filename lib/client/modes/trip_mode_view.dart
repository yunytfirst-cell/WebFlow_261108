import 'package:flutter/material.dart';
import '../trip_url/trip_url_window.dart';
import 'trip_frame.dart';
import 'trip_window.dart';

/// Trip 모드 (2026-12-07): 가운데에 비행기 창문(TripWindow)만 둔다.
/// 창문을 누르면 카운트가 오른다. 'CLICK TO COUNT' 문구와 사운드·리셋 아이콘은
/// 사용자 지시로 뺐다(v1.14.1). 창문은 비율을 지키며 남는 공간을 가득 채운다.
class TripModeView extends StatefulWidget {
  /// 차례로 이어서 재생할 영상 경로들 (v1.17.0)
  final List<String> videoPaths;

  /// URL 모드 주소들 (v1.18.0). 비어 있지 않으면 파일 대신 client/trip_url/ TripUrlWindow로 재생
  final List<String> urls;
  final int reloadToken;
  final bool playing;
  final int restartToken;

  /// URL 모드: 바뀌면 목록 첫 주소부터 다시 (설정 '배경' 버튼, v1.21.0). 파일의 [restartToken]과 따로
  final int urlRestartToken;
  final VoidCallback onIncrement;
  final double opacity;

  /// URL 모드 유리 버튼(AD) 보이기. 집중모드 화면 위로 나오지 않게 main이 끈다 (v1.18.4)
  final bool showDock;

  /// 액자 종류·볼록 렌즈·저장된 영상 위치, 끌기를 마쳤을 때 새 위치 (v1.19.0)
  final TripFrame frame;
  final bool lens;
  final Offset pan;
  final ValueChanged<Offset>? onPanChanged;

  const TripModeView({
    super.key,
    required this.videoPaths,
    this.urls = const [],
    this.reloadToken = 0,
    this.playing = true,
    this.restartToken = 0,
    this.urlRestartToken = 0,
    required this.onIncrement,
    this.opacity = 1.0,
    this.showDock = true,
    this.frame = TripFrame.airplane,
    this.lens = false,
    this.pan = Offset.zero,
    this.onPanChanged,
  });

  /// 남는 공간에서 창문이 차지하는 최대 비율 (가로·세로 각각).
  static const double fillRatio = 0.95;

  /// 창문 폭: 가로 한계와 (세로 한계 × 창 비율) 중 작은 값.
  static double windowWidthFor(
    Size space, [
    double aspectRatio = TripWindow.aspectRatio,
  ]) {
    final byWidth = space.width * fillRatio;
    final byHeight = space.height * fillRatio * aspectRatio;
    return byWidth < byHeight ? byWidth : byHeight;
  }

  @override
  State<TripModeView> createState() => _TripModeViewState();
}

class _TripModeViewState extends State<TripModeView> {
  /// 끌고 있는 동안의 영상 위치 (놓으면 onPanChanged로 저장)
  late Offset _pan = widget.pan;

  /// 끌기 거리 계산에 쓰는 영상 비율 (실제 비율과 조금 달라도 마우스보다 살짝 빠르거나 느릴 뿐이다)
  static const double dragVideoAspect = 16 / 9;

  @override
  void didUpdateWidget(TripModeView old) {
    super.didUpdateWidget(old);
    if (old.pan != widget.pan) _pan = widget.pan;
  }

  @override
  Widget build(BuildContext context) {
    final v = widget;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = TripModeView.windowWidthFor(
          constraints.biggest,
          v.frame.aspectRatio,
        );
        final box = Size(width, width / v.frame.aspectRatio);
        void panUpdate(DragUpdateDetails d) => setState(
          () => _pan = TripPan.drag(_pan, d.delta, box, dragVideoAspect),
        );
        void panEnd(DragEndDetails _) => v.onPanChanged?.call(_pan);
        return Opacity(
          opacity: v.opacity,
          child: Center(
            // URL 창은 액자 밖으로 펼치는 유리 버튼이 있어 누름을 안에서 받는다(바깥 GestureDetector는 크기 밖 누름을 버림)
            child: v.urls.isNotEmpty
                ? TripUrlWindow(
                    urls: v.urls,
                    restartToken: v.urlRestartToken,
                    playing: v.playing,
                    showDock: v.showDock,
                    onTap: v.onIncrement,
                    width: width,
                    frame: v.frame,
                    lens: v.lens,
                    pan: _pan,
                    onPanUpdate: panUpdate,
                    onPanEnd: panEnd,
                  )
                : GestureDetector(
                    onTap: v.onIncrement,
                    onPanUpdate: panUpdate,
                    onPanEnd: panEnd,
                    child: TripWindow(
                      videoPaths: v.videoPaths,
                      reloadToken: v.reloadToken,
                      playing: v.playing,
                      restartToken: v.restartToken,
                      width: width,
                      frame: v.frame,
                      lens: v.lens,
                      pan: _pan,
                    ),
                  ),
          ),
        );
      },
    );
  }
}
