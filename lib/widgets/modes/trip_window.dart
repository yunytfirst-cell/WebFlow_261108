import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'trip_frame.dart';

/// Trip 모드의 비행기 창문 (2026-12-07 사용자 첨부 사진 기준).
/// 짙은 갈색 벽 → 밝은 회색 테두리 → 세로로 긴 둥근 창(위쪽 블라인드 손잡이).
/// 창 안에는 설정 '여행배경' 영상들을 소리 없이 차례로 이어서 재생하고(끝나면 처음으로, 1개면 반복),
/// 없으면 노을 하늘을 그린다.
/// 영상 재생기는 이 위젯이 직접 만들고 정리한다(Trip 모드가 아니면 재생하지 않음).
class TripWindow extends StatefulWidget {
  /// 차례로 재생할 영상 경로 (v1.17.0 사용자 지시: 폴더 안 전부 / 고른 파일들 연속 재생)
  final List<String> videoPaths;
  final double width;

  /// 값이 바뀌면 영상 재생기를 새로 만들고 보던 위치부터 잇는다
  /// (다른 모니터로 옮기면 video_player_win 영상이 멈추는 문제, MonitorTracker).
  final int reloadToken;

  /// 타이머가 도는 중이면 재생, 아니면 그 자리에서 멈춤 (v1.14.10 사용자 지시).
  final bool playing;

  /// 값이 바뀌면 영상을 처음 위치(0초)로 되돌린다 (하단 리셋 버튼, v1.14.10).
  final int restartToken;

  /// 액자 종류·볼록 렌즈·영상 위치(-1~1) (v1.19.0)
  final TripFrame frame;
  final bool lens;
  final Offset pan;

  const TripWindow({
    super.key,
    required this.videoPaths,
    required this.width,
    this.reloadToken = 0,
    this.playing = true,
    this.restartToken = 0,
    this.frame = TripFrame.airplane,
    this.lens = false,
    this.pan = Offset.zero,
  });

  // ── 액자 = 사용자 사진에서 잘라 낸 PNG (v1.14.5) ──
  // tools/trip_frame/make_frame.py가 reference.png(717×851)에서 유리 구멍을 투명하게 뚫고
  // 가장자리를 검정으로 어둡게 해 assets/images/trip_window_frame.png를 만든다.
  // 아래 구멍 수치는 그 스크립트와 **반드시 같아야** 한다(원본 픽셀 기준).
  static const String frameAsset = 'assets/images/trip_window_frame.png';
  // v1.16.12 사용자 지시 "image/airframe.png 그대로 적용": 액자 = 사용자가 오려 낸 airframe.png(753x916)
  // + 왼쪽 투명 여백 16px(유리 가운데 = 이미지 가운데). 유리 수치는 원본 사진(reference.png) 픽셀 값에
  // airframe 배율·이동을 적용한다: x * srcScale + padX, y * srcScale + shiftY (make_frame.py S, SHIFT_Y, PAD_LEFT).
  static const double srcScale = 1.078, padX = 15, shiftY = -1;
  static const double imageWidth = 768, imageHeight = 916;
  static const double aspectRatio = imageWidth / imageHeight;
  // v1.16.13: 실제 유리 경계를 재서 103·581 → 107·578 (흰 테두리 반사광을 뚫지 않게)
  static const double glassLeft = 107 * srcScale + padX,
      glassRight = 578 * srcScale + padX;
  // 영상을 자르는 윗선. PNG 구멍 윗선(110 → 117.6)보다 조금 위에서 자르고 블라인드는 PNG가 덮는다.
  static const double glassTop = 104 * srcScale + shiftY;
  static const double glassBottom = 766 * srcScale + shiftY;
  static const double topRadius = 320 * srcScale,
      topCurveEndY = 290 * srcScale + shiftY;
  static const double bottomRadius = 215 * srcScale,
      bottomCurveStartY = 551 * srcScale + shiftY;
  static const double glassGrow = 3; // 구멍을 바깥으로 넓힌 픽셀

  static const List<Color> skyColors = [
    Color(0xFFAFC0CA),
    Color(0xFFE9C9A6),
    Color(0xFFF2C49A),
  ];
  static const List<double> skyStops = [0.0, 0.55, 1.0];

  /// 원본 픽셀 y에서 유리 좌우가 안으로 들어간 양.
  static double glassInsetAt(double y) {
    if (y < topCurveEndY) {
      final d = topCurveEndY - y;
      return topRadius - math.sqrt(math.max(topRadius * topRadius - d * d, 0));
    }
    if (y > bottomCurveStartY) {
      final d = y - bottomCurveStartY;
      return bottomRadius -
          math.sqrt(math.max(bottomRadius * bottomRadius - d * d, 0));
    }
    return 0;
  }

  /// 창 폭 [w]일 때 유리 구멍 경로 (영상을 이 모양으로 자른다).
  static Path glassPath(double w) {
    final s = w / imageWidth;
    final left = <Offset>[], right = <Offset>[];
    for (double y = glassTop - glassGrow; y <= glassBottom; y += 2) {
      final k = glassInsetAt(y);
      if (glassLeft + k > glassRight - k) break;
      left.add(Offset((glassLeft + k - glassGrow) * s, y * s));
      right.add(Offset((glassRight - k + glassGrow) * s, y * s));
    }
    return Path()..addPolygon([...left, ...right.reversed], true);
  }

  static const List<String> videoExtensions = [
    '.mp4',
    '.mov',
    '.avi',
    '.wmv',
    '.mkv',
  ];

  static bool isVideo(String path) =>
      videoExtensions.any((ext) => path.toLowerCase().endsWith(ext));

  @override
  State<TripWindow> createState() => _TripWindowState();
}

class _TripWindowState extends State<TripWindow> {
  VideoPlayerController? _controller;

  /// 지금 재생 중인 영상 번호 (videoPaths 안)
  int _index = 0;

  /// 불러오기 순번: 늦게 끝난 예전 불러오기가 새 영상을 덮지 않게 한다
  int _loadSerial = 0;

  /// 다음 영상으로 넘어가는 중 (끝 알림이 여러 번 와도 한 번만 넘어감)
  bool _advancing = false;

  @visibleForTesting
  int get currentIndex => _index;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TripWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.videoPaths, widget.videoPaths)) {
      _index = 0;
      _load();
    } else if (oldWidget.reloadToken != widget.reloadToken) {
      _load(resume: true);
    }
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (oldWidget.restartToken != widget.restartToken) c.seekTo(Duration.zero);
    if (oldWidget.playing != widget.playing) {
      widget.playing ? c.play() : c.pause();
    }
  }

  Future<void> _load({bool resume = false, int skipped = 0}) async {
    final serial = ++_loadSerial;
    final old = _controller;
    final Duration? resumeAt = resume ? old?.value.position : null;
    old?.removeListener(_onTick);
    _controller = null;
    _advancing = false;
    if (mounted) setState(() {});
    await old?.dispose();
    final paths = widget.videoPaths;
    if (paths.isEmpty) return;
    _index %= paths.length;
    final path = paths[_index];
    // 열 수 없는 파일은 건너뛴다 (목록을 한 바퀴 돌면 멈춤)
    Future<void> skip() async {
      if (skipped + 1 >= paths.length || serial != _loadSerial || !mounted) {
        return;
      }
      _index = (_index + 1) % paths.length;
      await _load(skipped: skipped + 1);
    }

    if (!TripWindow.isVideo(path) || !await File(path).exists()) {
      await skip();
      return;
    }
    final c = VideoPlayerController.file(File(path));
    try {
      await c.initialize();
      // 1개면 반복, 여러 개면 끝날 때 다음 영상으로 (_onTick)
      await c.setLooping(paths.length == 1);
      await c.setVolume(0.0);
      if (resumeAt != null) await c.seekTo(resumeAt);
      if (!mounted || serial != _loadSerial) {
        await c.dispose();
        return;
      }
      c.addListener(_onTick);
      setState(() => _controller = c);
      if (widget.playing) await c.play();
    } catch (e) {
      debugPrint('여행배경 영상 로드 에러: $e');
      await c.dispose();
      await skip();
    }
  }

  /// 영상이 끝까지 가면 다음 영상(마지막이면 처음)을 연다.
  void _onTick() {
    final c = _controller;
    if (c == null || _advancing || widget.videoPaths.length < 2) return;
    final v = c.value;
    if (!v.isInitialized || v.duration <= Duration.zero) return;
    if (v.isCompleted || (!v.isPlaying && v.position >= v.duration)) {
      _advancing = true;
      _index = (_index + 1) % widget.videoPaths.length;
      _load();
    }
  }

  @override
  void dispose() {
    _loadSerial++;
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  Widget _view() {
    final c = _controller;
    if (c != null && c.value.isInitialized) {
      return LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            Positioned.fromRect(
              rect: TripPan.place(
                widget.pan,
                box.biggest,
                c.value.size.aspectRatio,
              ),
              child: VideoPlayer(c),
            ),
          ],
        ),
      );
    }
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: TripWindow.skyColors,
          stops: TripWindow.skyStops,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w / widget.frame.aspectRatio;
    return SizedBox(
      key: const ValueKey('tripWindow'),
      width: w,
      height: h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. 유리 구멍 모양으로 자른 영상(없으면 노을 하늘)
          TripGlass(frame: widget.frame, lens: widget.lens, child: _view()),
          // 2. 사진에서 잘라 낸 액자 (유리 부분은 투명)
          IgnorePointer(
            child: Image.asset(widget.frame.asset, fit: BoxFit.fill),
          ),
        ],
      ),
    );
  }
}
