import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 재생 버튼 — 물 차오르기 (2026-12-07 사용자 지시, 시안 C안 "빛 링 + 기포", v1.14.7).
/// 타이머가 흐른 비율 [progress](0~1)만큼 버튼 안에 아래에서부터 물이 차오르고,
/// 색은 초록 → 노랑 → 빨강으로 바뀐다. 테두리 빛 링이 같은 비율로 돌고,
/// 재생 중([isRunning])에만 기포가 올라간다(멈추면 애니메이션도 멈춤 = 실행 속도).
class WaterFillButton extends StatefulWidget {
  final double progress;
  final bool isRunning;
  final double size;
  final VoidCallback onPressed;
  final String? tooltip;

  const WaterFillButton({
    super.key,
    required this.progress,
    required this.isRunning,
    required this.size,
    required this.onPressed,
    this.tooltip,
  });

  /// 물 색 (시작 → 중간 → 끝).
  static const List<Color> waterColors = [
    Color(0xFF22C55E), // 초록
    Color(0xFFEAB308), // 노랑
    Color(0xFFEF4444), // 빨강
  ];

  static const Color emptyColor = Color(0xFF15181D); // 빈 버튼 안쪽
  static const Color ringTrackColor = Color(0xFF2A2F37); // 링 바탕
  static const double ringWidthRatio = 0.06; // 링 두께 / 버튼 지름
  static const double ringGapRatio = 0.04; // 링과 물 원 사이 / 버튼 지름
  static const double iconRatio = 0.42; // 아이콘 / 버튼 지름
  static const Duration bubblePeriod = Duration(milliseconds: 2600);

  /// 기포: (가로 위치 0~1, 지름 / 버튼 지름, 시작 지연 0~1).
  static const List<(double, double, double)> bubbles = [
    (0.25, 0.045, 0.0),
    (0.50, 0.030, 0.35),
    (0.72, 0.050, 0.65),
  ];

  /// 흐른 비율 [p]의 물 색 (세 색 사이를 고르게 섞는다).
  static Color colorAt(double p) {
    final t = p.clamp(0.0, 1.0) * (waterColors.length - 1);
    final i = math.min(t.floor(), waterColors.length - 2);
    return Color.lerp(waterColors[i], waterColors[i + 1], t - i)!;
  }

  @override
  State<WaterFillButton> createState() => _WaterFillButtonState();
}

class _WaterFillButtonState extends State<WaterFillButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bubble = AnimationController(
    vsync: this,
    duration: WaterFillButton.bubblePeriod,
  );

  @override
  void initState() {
    super.initState();
    _syncBubble();
  }

  @override
  void didUpdateWidget(WaterFillButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isRunning != widget.isRunning) _syncBubble();
  }

  void _syncBubble() {
    if (widget.isRunning) {
      _bubble.repeat();
    } else {
      _bubble.stop();
    }
  }

  @override
  void dispose() {
    _bubble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    Widget button = GestureDetector(
      onTap: widget.onPressed,
      child: SizedBox(
        width: s,
        height: s,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(s),
              painter: _WaterPainter(
                progress: widget.progress.clamp(0.0, 1.0),
                showBubbles: widget.isRunning,
                bubble: _bubble,
              ),
            ),
            Icon(
              widget.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: s * WaterFillButton.iconRatio,
              color: Colors.white,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1))],
            ),
          ],
        ),
      ),
    );
    button = MouseRegion(cursor: SystemMouseCursors.click, child: button);
    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

class _WaterPainter extends CustomPainter {
  final double progress;
  final bool showBubbles;
  final Animation<double> bubble;

  _WaterPainter({
    required this.progress,
    required this.showBubbles,
    required this.bubble,
  }) : super(repaint: bubble);

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    final center = size.center(Offset.zero);
    final ringW = d * WaterFillButton.ringWidthRatio;
    final ringR = (d - ringW) / 2;
    final innerR = ringR - ringW / 2 - d * WaterFillButton.ringGapRatio;
    final color = WaterFillButton.colorAt(progress);

    // 1. 링 바탕 + 흐른 만큼의 빛 링 (12시 방향부터 시계 방향)
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringW
        ..color = WaterFillButton.ringTrackColor,
    );
    if (progress > 0) {
      final arc = Rect.fromCircle(center: center, radius: ringR);
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringW
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawArc(arc, -math.pi / 2, 2 * math.pi * progress, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = ringW * 2
            ..color = color.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      canvas.drawArc(arc, -math.pi / 2, 2 * math.pi * progress, false, ring);
    }

    // 2. 안쪽 원: 빈 바탕 → 아래부터 물 → 기포 → 유리 하이라이트
    final inner = Rect.fromCircle(center: center, radius: innerR);
    canvas.save();
    canvas.clipPath(Path()..addOval(inner));
    canvas.drawRect(inner, Paint()..color = WaterFillButton.emptyColor);
    final top = inner.bottom - inner.height * progress;
    if (progress > 0) {
      canvas.drawRect(Rect.fromLTRB(inner.left, top, inner.right, inner.bottom), Paint()..color = color);
      // 수면 반사선
      canvas.drawRect(
        Rect.fromLTRB(inner.left, top, inner.right, top + math.max(1.0, d * 0.01)),
        Paint()..color = Colors.white.withValues(alpha: 0.45),
      );
      if (showBubbles) {
        final waterH = inner.bottom - top;
        final paint = Paint()..color = Colors.white.withValues(alpha: 0.75);
        for (final (x, r, delay) in WaterFillButton.bubbles) {
          final t = (bubble.value + delay) % 1.0;
          final y = inner.bottom - waterH * t;
          final fade = t < 0.15 ? t / 0.15 : 1 - (t - 0.15) / 0.85;
          canvas.drawCircle(
            Offset(inner.left + inner.width * x, y),
            d * r / 2,
            paint..color = Colors.white.withValues(alpha: 0.75 * fade),
          );
        }
      }
    }
    canvas.drawRect(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0.0)],
          stops: const [0.0, 0.5],
        ).createShader(inner),
    );
    canvas.restore();
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(_WaterPainter old) =>
      old.progress != progress || old.showBubbles != showBubbles;
}
