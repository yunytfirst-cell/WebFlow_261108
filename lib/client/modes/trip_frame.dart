import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../common/trip_look.dart';
import '../trip_url/glass_dock.dart' show DockArc;
import 'trip_window.dart';

export '../../common/trip_look.dart';

/// 액자 종류마다 유리·AD 버튼 모양 (수치는 [TripFrame])
extension TripFrameShape on TripFrame {
  /// 영상을 유리보다 이만큼(그림 픽셀) 넓게 잘라 틈이 안 보이게 한다 (넘친 곳은 액자가 덮음)
  static const double glassGrow = 6;

  /// 액자 폭 [w]일 때 영상을 자르는 모양
  Path glassPath(double w) {
    if (this == TripFrame.airplane) return TripWindow.glassPath(w);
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
