import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../trip_url/glass_dock.dart' show DockArc;
import 'trip_window.dart';

/// Trip 모드 액자 종류 (v1.19.0 사용자 지시 "전철 창문·잠수함 둥근 창문 3D·비행기 조종석 창문, 설정에서 변경").
/// 그림 = Runway로 만든 원본(tools/trip_frame/src_*.png)에서 cut_frames.py가 유리를 뚫은 PNG.
/// [glass]는 그 스크립트가 출력한 유리 자리(그림 픽셀) — 그림을 바꾸면 함께 바꾼다. 이름(name)이 저장값이다.
enum TripFrame {
  airplane(
    label: '비행기 창문',
    icon: Icons.flight,
    asset: TripWindow.frameAsset,
    size: Size(TripWindow.imageWidth, TripWindow.imageHeight),
    glass: Rect.zero, // TripWindow.glassPath가 정한다
    dockCenter: Offset(0.529, 0.771),
    dockClosed: (0.388, 40),
    dockOpen: (0.515, 36),
  ),
  train(
    label: '전철 창문',
    icon: Icons.train,
    asset: 'assets/images/trip_frame_train.png',
    size: Size(1200, 574),
    glass: Rect.fromLTRB(108, 100, 1092, 474),
    radius: 62,
    dockCenter: Offset(0.6, 0.12),
    dockClosed: (0.447, 41),
    dockOpen: (0.447, 41),
  ),
  submarine(
    label: '잠수함 둥근 창',
    icon: Icons.sailing,
    asset: 'assets/images/trip_frame_submarine.png',
    size: Size(1000, 1000),
    glass: Rect.fromLTRB(156, 147, 845, 852),
    radius: 360, // 반지름 이상 = 타원
    dockCenter: Offset(0.5, 0.5),
    dockClosed: (0.415, 45),
    dockOpen: (0.54, 38),
  ),
  cockpit(
    label: '비행기 조종석',
    icon: Icons.airplanemode_active,
    asset: 'assets/images/trip_frame_cockpit.png',
    size: Size(1400, 740),
    glass: Rect.fromLTRB(20, 121, 1378, 544),
    dockCenter: Offset(0.6, 0.17),
    dockClosed: (0.439, 43),
    dockOpen: (0.439, 43),
  );

  const TripFrame({
    required this.label,
    required this.icon,
    required this.asset,
    required this.size,
    required this.glass,
    this.radius = 0,
    required this.dockCenter,
    required this.dockClosed,
    required this.dockOpen,
  });

  final String label;
  final IconData icon;
  final String asset;

  /// 그림 크기와 유리 자리·모서리 반지름 (그림 픽셀)
  final Size size;
  final Rect glass;
  final double radius;

  /// AD 유리 버튼 원호: 중심과 (반지름, 각도°) — 모두 액자 폭 대비
  final Offset dockCenter;
  final (double, double) dockClosed, dockOpen;

  double get aspectRatio => size.width / size.height;

  /// 영상을 유리보다 이만큼(그림 픽셀) 넓게 잘라 틈이 안 보이게 한다 (넘친 곳은 액자가 덮음)
  static const double glassGrow = 6;

  static TripFrame byName(Object? name) => TripFrame.values.firstWhere(
    (f) => f.name == name,
    orElse: () => TripFrame.airplane,
  );

  /// 액자 폭 [w]일 때 영상을 자르는 모양
  Path glassPath(double w) {
    if (this == airplane) return TripWindow.glassPath(w);
    final k = w / size.width;
    final r = glass.inflate(glassGrow);
    final rect = Rect.fromLTRB(
      math.max(0, r.left) * k,
      r.top * k,
      math.min(size.width, r.right) * k,
      r.bottom * k,
    );
    if (radius * 2 >= glass.shortestSide) return Path()..addOval(rect);
    return Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius * k)));
  }

  DockArc dockArc(double w) {
    const deg = math.pi / 180;
    return DockArc(
      center: dockCenter * w,
      closedRadius: dockClosed.$1 * w,
      closedAngle: dockClosed.$2 * deg,
      openRadius: dockOpen.$1 * w,
      openAngle: dockOpen.$2 * deg,
    );
  }
}

/// 유리 안: 영상([child])을 액자 유리 모양으로 자르고, [lens]면 볼록 유리 느낌을 더한다 (파일·URL 모드 공통).
class TripGlass extends StatelessWidget {
  final TripFrame frame;
  final bool lens;
  final Widget child;

  const TripGlass({
    super.key,
    required this.frame,
    required this.lens,
    required this.child,
  });

  /// 볼록 렌즈일 때 영상 확대
  static const double lensScale = 1.06;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: _GlassClipper(frame),
    // 켜고 꺼도 영상 재생기가 다시 만들어지지 않게 구조는 늘 같다
    child: CustomPaint(
      foregroundPainter: lens ? _LensPainter(frame) : null,
      child: Transform.scale(scale: lens ? lensScale : 1, child: child),
    ),
  );
}

/// 볼록 유리: 가장자리로 갈수록 어둡고, 왼쪽 위에 둥근 반사광, 오른쪽 아래에 옅은 되비침.
class _LensPainter extends CustomPainter {
  final TripFrame frame;
  const _LensPainter(this.frame);

  static const double edgeAlpha = 0.5, shineAlpha = 0.34, bounceAlpha = 0.14;

  @override
  void paint(Canvas canvas, Size size) {
    final path = frame.glassPath(size.width);
    final g = path.getBounds();
    void glow(Offset at, Size s, double alpha) {
      final r = Rect.fromCenter(center: at, width: s.width, height: s.height);
      canvas.drawOval(
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: alpha),
              Colors.white.withValues(alpha: 0),
            ],
            transform: _Squash(r),
          ).createShader(r),
      );
    }

    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      g,
      Paint()
        ..shader = RadialGradient(
          radius: 0.5,
          colors: [
            Colors.transparent,
            Colors.transparent,
            Colors.black.withValues(alpha: edgeAlpha),
          ],
          stops: const [0, 0.62, 1],
          transform: _Squash(g),
        ).createShader(g),
    );
    glow(
      g.topLeft + Offset(g.width * 0.3, g.height * 0.17),
      Size(g.width * 0.5, g.height * 0.22),
      shineAlpha,
    );
    glow(
      g.topLeft + Offset(g.width * 0.7, g.height * 0.88),
      Size(g.width * 0.42, g.height * 0.14),
      bounceAlpha,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LensPainter old) => old.frame != frame;
}

/// 원 그라데이션을 사각형에 맞는 타원으로 늘인다 (RadialGradient는 짧은 변 기준 원이라).
class _Squash extends GradientTransform {
  final Rect r;
  const _Squash(this.r);
  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final s = r.shortestSide;
    final c = r.center;
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(r.width / s, r.height / s, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}

class _GlassClipper extends CustomClipper<Path> {
  final TripFrame frame;
  const _GlassClipper(this.frame);
  @override
  Path getClip(Size size) => frame.glassPath(size.width);
  @override
  bool shouldReclip(_GlassClipper old) => old.frame != frame;
}

/// 액자 안 영상 위치 옮기기 계산 (v1.19.0 "영상 위치를 좌우상하 마우스로 이동").
/// 위치는 가로·세로 -1~1. 창보다 넘치는 여유만큼 움직이고, 여유가 없는 쪽은 [minTravel]까지
/// 움직이면서 빈틈이 안 보일 만큼만 확대한다. URL 모드는 같은 식을 coverScript(JS)가 쓴다.
class TripPan {
  static const double minTravel = 0.18; // 창 크기 대비 최소 이동 폭(한쪽)

  static Offset clamp(Offset p) =>
      Offset(p.dx.clamp(-1.0, 1.0), p.dy.clamp(-1.0, 1.0));

  static Size _cover(Size box, double aspect) {
    final w = math.max(box.width, box.height * aspect);
    return Size(w, w / aspect);
  }

  /// 위치 1일 때 움직인 거리(px)
  static Size travel(Size box, double aspect) {
    final c = _cover(box, aspect);
    return Size(
      math.max((c.width - box.width) / 2, box.width * minTravel),
      math.max((c.height - box.height) / 2, box.height * minTravel),
    );
  }

  /// 마우스로 [delta]px 끌었을 때 새 위치
  static Offset drag(Offset pan, Offset delta, Size box, double aspect) {
    final t = travel(box, aspect);
    return clamp(pan + Offset(delta.dx / t.width, delta.dy / t.height));
  }

  /// 영상을 놓을 자리 (늘 [box]를 빈틈없이 덮는다)
  static Rect place(Offset pan, Size box, double aspect) {
    final c = _cover(box, aspect), t = travel(box, aspect);
    final d = Offset(pan.dx * t.width, pan.dy * t.height);
    final s = [
      1.0,
      (box.width + 2 * d.dx.abs()) / c.width,
      (box.height + 2 * d.dy.abs()) / c.height,
    ].reduce(math.max);
    return Rect.fromCenter(
      center: box.center(Offset.zero) + d,
      width: c.width * s,
      height: c.height * s,
    );
  }
}
