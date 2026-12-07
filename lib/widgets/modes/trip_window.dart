import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Trip 모드의 비행기 창문 (2026-12-07 사용자 첨부 사진 기준).
/// 짙은 갈색 벽 → 밝은 회색 테두리 → 세로로 긴 둥근 창(위쪽 블라인드 손잡이).
/// 창 안에는 설정 '여행배경' 영상을 소리 없이 반복 재생하고, 없으면 노을 하늘을 그린다.
/// 영상 재생기는 이 위젯이 직접 만들고 정리한다(Trip 모드가 아니면 재생하지 않음).
class TripWindow extends StatefulWidget {
  final String videoPath;
  final double width;


  /// 값이 바뀌면 영상 재생기를 새로 만들고 보던 위치부터 잇는다
  /// (다른 모니터로 옮기면 video_player_win 영상이 멈추는 문제, MonitorTracker).
  final int reloadToken;

  /// 타이머가 도는 중이면 재생, 아니면 그 자리에서 멈춤 (v1.14.10 사용자 지시).
  final bool playing;

  /// 값이 바뀌면 영상을 처음 위치(0초)로 되돌린다 (하단 리셋 버튼, v1.14.10).
  final int restartToken;

  const TripWindow({
    super.key,
    required this.videoPath,
    required this.width,
    this.reloadToken = 0,
    this.playing = true,
    this.restartToken = 0,
  });

  // ── 액자 = 사용자 사진에서 잘라 낸 PNG (v1.14.5) ──
  // tools/trip_frame/make_frame.py가 reference.png(717×851)에서 유리 구멍을 투명하게 뚫고
  // 가장자리를 검정으로 어둡게 해 assets/images/trip_window_frame.png를 만든다.
  // 아래 구멍 수치는 그 스크립트와 **반드시 같아야** 한다(원본 픽셀 기준).
  static const String frameAsset = 'assets/images/trip_window_frame.png';
  // 좌우 대칭 액자(v1.16.1): 유리 가운데 기준으로 폭 L+R = 684 (make_frame.py)
  static const double imageWidth = 684, imageHeight = 851;
  static const double aspectRatio = imageWidth / imageHeight;
  static const double glassLeft = 103, glassRight = 581;
  static const double glassTop = 107; // 블라인드 아래 끝 (위쪽은 여기서 자른다)
  static const double glassBottom = 766;
  static const double topRadius = 320, topCurveEndY = 290;
  static const double bottomRadius = 215, bottomCurveStartY = 551;
  static const double glassGrow = 3; // 구멍을 바깥으로 넓힌 픽셀

  /// 구멍 위 모서리 둥글기 반지름 (v1.16.10 사용자 지적 "위쪽 끝부분 테두리 폭이 뾰족").
  /// 윗선과 위쪽 큰 원호가 각지게 만나던 곳을 이 반지름 원으로 잇는다. make_frame.py FILLET과 같아야 한다.
  static const double topFillet = 45;

  /// 구멍 윗선 (넓힌 만큼 위)
  static const double _holeTop = glassTop - glassGrow;
  static const double _filletCy = _holeTop + topFillet;
  static final double _filletCx = topRadius -
      math.sqrt(math.pow(topRadius - topFillet, 2) - math.pow(_filletCy - topCurveEndY, 2));
  static const double _filletEndY = topCurveEndY +
      (_filletCy - topCurveEndY) * topRadius / (topRadius - topFillet);

  static const List<Color> skyColors = [
    Color(0xFFAFC0CA),
    Color(0xFFE9C9A6),
    Color(0xFFF2C49A),
  ];
  static const List<double> skyStops = [0.0, 0.55, 1.0];

  /// 원본 픽셀 y에서 유리 좌우가 안으로 들어간 양.
  static double glassInsetAt(double y) {
    if (y < _filletEndY) {
      final d = y - _filletCy;
      return _filletCx - math.sqrt(math.max(topFillet * topFillet - d * d, 0));
    }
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
    for (double y = _holeTop; y <= glassBottom; y += 2) {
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TripWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoPath != widget.videoPath) {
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

  Future<void> _load({bool resume = false}) async {
    final old = _controller;
    final Duration? resumeAt = resume ? old?.value.position : null;
    _controller = null;
    if (mounted) setState(() {});
    await old?.dispose();
    final path = widget.videoPath;
    if (path.isEmpty || !TripWindow.isVideo(path)) return;
    final file = File(path);
    if (!await file.exists()) return;
    final c = VideoPlayerController.file(file);
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0.0);
      if (resumeAt != null) await c.seekTo(resumeAt);
      if (!mounted || widget.videoPath != path) {
        await c.dispose();
        return;
      }
      setState(() => _controller = c);
      if (widget.playing) await c.play();
    } catch (e) {
      debugPrint('여행배경 영상 로드 에러: $e');
      await c.dispose();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Widget _view() {
    final c = _controller;
    if (c != null && c.value.isInitialized) {
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: c.value.size.width,
          height: c.value.size.height,
          child: VideoPlayer(c),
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
    final h = w / TripWindow.aspectRatio;
    return SizedBox(
      key: const ValueKey('tripWindow'),
      width: w,
      height: h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. 유리 구멍 모양으로 자른 영상(없으면 노을 하늘)
          ClipPath(clipper: _GlassClipper(), child: _view()),
          // 2. 사진에서 잘라 낸 액자 (유리 부분은 투명)
          IgnorePointer(
            child: Image.asset(TripWindow.frameAsset, fit: BoxFit.fill),
          ),
        ],
      ),
    );
  }
}

class _GlassClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => TripWindow.glassPath(size.width);

  @override
  bool shouldReclip(_GlassClipper oldClipper) => false;
}
