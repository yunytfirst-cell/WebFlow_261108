import 'dart:io';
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

  const TripWindow({
    super.key,
    required this.videoPath,
    required this.width,
    this.reloadToken = 0,
  });

  /// 창 전체 가로:세로 비율 (사진 517×625).
  static const double aspectRatio = 517 / 625;

  // ── 액자 규격 (v1.14.4, Figma "Flow Trip 창문 액자" 1:2와 같은 값) ──
  // 바깥 → 안쪽 순서로: 벽 → 바깥 테 → 밝은 테두리 → 안쪽 턱 → 유리.
  // 위치·두께는 창 폭(W)·높이(H) 비율, 모서리는 짧은 변 × capsuleRadius.
  static const double capsuleRadius = 0.48;
  static const double wallRadiusRatio = 0.08; // × W
  static const double shellInsetX = 0.045, shellInsetY = 0.01; // × W, × H
  static const double bezelInset = 0.022; // × W
  static const double bevelInset = 0.075; // × W (위는 ×1.15, 아래는 ×1.0)
  static const double bevelTopFactor = 1.15;
  static const double glassInset = 0.012; // × W
  static const double slotWidth = 0.32, slotHeight = 0.022; // × W, × H

  // 색 (왼쪽에서 빛이 들어오는 입체감: 왼쪽 밝고 오른쪽 어둡다)
  static const List<Color> wallColors = [Color(0xFF2E2821), Color(0xFF1A1612), Color(0xFF050403)];
  static const List<double> wallStops = [0.0, 0.7, 1.0];
  static const List<Color> shellColors = [Color(0xFF4A433A), Color(0xFF2A251F), Color(0xFF141210)];
  static const Color shellRim = Color(0x4DD9D0BF);
  static const List<Color> bezelColors = [Color(0xFFECE5D6), Color(0xFFCFC7B7), Color(0xFF8E8679), Color(0xFF5E574D)];
  static const List<double> bezelStops = [0.0, 0.3, 0.75, 1.0];
  static const List<Color> bevelColors = [Color(0xFFB7AE9E), Color(0xFF7C7468), Color(0xFF3F3A33)];
  static const List<Color> slotColors = [Color(0xFF7D766B), Color(0xFFC9C1B2)];
  static const Color slotBorder = Color(0x993A352E);
  static const List<Color> skyColors = [Color(0xFFAFC0CA), Color(0xFFE9C9A6), Color(0xFFF2C49A)];
  static const List<double> skyStops = [0.0, 0.55, 1.0];
  static const Color glassShadow = Color(0x8C000000); // 유리 안쪽 그림자
  static const Offset glassShadowOffset = Offset(-3, 4);
  static const double glassShadowBlur = 7.0; // sigma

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
      await c.play();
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

  static LinearGradient _leftLit(List<Color> colors, [List<double>? stops]) =>
      LinearGradient(colors: colors, stops: stops);

  static BorderRadius _capsule(Rect r) =>
      BorderRadius.circular(r.shortestSide * TripWindow.capsuleRadius);

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w / TripWindow.aspectRatio;
    final shell = Rect.fromLTWH(
      w * TripWindow.shellInsetX,
      h * TripWindow.shellInsetY,
      w * (1 - 2 * TripWindow.shellInsetX),
      h * (1 - 2 * TripWindow.shellInsetY),
    );
    final bezel = shell.deflate(w * TripWindow.bezelInset);
    final ii = w * TripWindow.bevelInset;
    final bevel = Rect.fromLTRB(
      bezel.left + ii,
      bezel.top + ii * TripWindow.bevelTopFactor,
      bezel.right - ii,
      bezel.bottom - ii,
    );
    final glass = bevel.deflate(w * TripWindow.glassInset);
    final slotW = w * TripWindow.slotWidth, slotH = h * TripWindow.slotHeight;
    final slot = Rect.fromLTWH(
      (w - slotW) / 2,
      bezel.top + (ii * TripWindow.bevelTopFactor - slotH) / 2,
      slotW,
      slotH,
    );

    Widget at(Rect r, Widget child) => Positioned.fromRect(rect: r, child: child);

    return SizedBox(
      key: const ValueKey('tripWindow'),
      width: w,
      height: h,
      child: Stack(
        children: [
          // 1. 벽: 가운데 짙은 갈색 → 가장자리 거의 검정 (검정 배경에 녹아든다)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(w * TripWindow.wallRadiusRatio),
                gradient: const RadialGradient(
                  colors: TripWindow.wallColors,
                  stops: TripWindow.wallStops,
                ),
              ),
            ),
          ),
          // 2. 바깥 테 (얇은 밝은 테두리 + 아래 그림자)
          at(shell, DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _capsule(shell),
              gradient: _leftLit(TripWindow.shellColors),
              border: Border.all(color: TripWindow.shellRim, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0xB3000000), offset: Offset(0, 6), blurRadius: 24),
              ],
            ),
          )),
          // 3. 밝은 테두리: 크림 → 회갈색
          at(bezel, DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _capsule(bezel),
              gradient: _leftLit(TripWindow.bezelColors, TripWindow.bezelStops),
              boxShadow: const [
                BoxShadow(color: Color(0x8C000000), offset: Offset(2, 4), blurRadius: 14),
              ],
            ),
          )),
          // 4. 안쪽 턱
          at(bevel, DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _capsule(bevel),
              gradient: _leftLit(TripWindow.bevelColors),
            ),
          )),
          // 5. 유리: 영상(없으면 노을 하늘) + 안쪽 그림자
          at(glass, ClipRRect(
            borderRadius: _capsule(glass),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _view(),
                IgnorePointer(
                  child: CustomPaint(painter: _InnerShadowPainter(_capsule(glass))),
                ),
              ],
            ),
          )),
          // 6. 블라인드 홈 (테두리 위쪽 띠 가운데)
          at(slot, DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(slotH / 2),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: TripWindow.slotColors,
              ),
              border: Border.all(color: TripWindow.slotBorder),
            ),
          )),
        ],
      ),
    );
  }
}

/// 유리 둘레 안쪽 그림자 (Figma INNER_SHADOW: 검정 55%, x −3, y 4, 흐림 14).
class _InnerShadowPainter extends CustomPainter {
  final BorderRadius radius;
  _InnerShadowPainter(this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = radius.toRRect(Offset.zero & size);
    canvas.clipRRect(rrect);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(40))
      ..addRRect(rrect.shift(TripWindow.glassShadowOffset));
    canvas.drawPath(
      outside,
      Paint()
        ..color = TripWindow.glassShadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, TripWindow.glassShadowBlur),
    );
  }

  @override
  bool shouldRepaint(_InnerShadowPainter old) => old.radius != radius;
}
