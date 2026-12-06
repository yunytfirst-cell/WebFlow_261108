import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'focus_mode_steps.dart';

/// 전체화면 집중모드 화면 (2026-12-06 사용자 지시).
/// 엔터·클릭·터치마다 다음 글로 넘어가고, 마지막 글 다음에 누르면 [onFinish]를 부른다.
/// Esc를 누르면 중간에 끝난다. 배경은 '깊은 바다'(Figma A안, v1.12.0): 짙은 남색 그라데이션 위로
/// 흐린 파랑·청록 빛이 아주 느리게 떠다니고 아래에 가는 물결선이 흐른다. 글 빛은 파랑 계열 안에서 바뀐다.
class FocusModeScreen extends StatefulWidget {
  final VoidCallback onFinish;
  final List<String> steps;

  const FocusModeScreen({
    super.key,
    required this.onFinish,
    this.steps = focusModeSteps,
  });

  /// 글마다 돌아가며 쓰는 글 빛 색 (파랑 계열만, 사용자 선택 2026-12-06)
  static const List<Color> glowColors = [
    Color(0xFF4FC3F7), // 하늘
    Color(0xFF26C6DA), // 청록
    Color(0xFF5C9DFF), // 파랑
    Color(0xFF8C9EFF), // 남보라
    Color(0xFF4DD0E1), // 옅은 청록
    Color(0xFF82B1FF), // 연파랑
    Color(0xFF40A9FF), // 맑은 파랑
  ];
  static const Color textColor = Color(0xFFEAF6FF);
  /// 바탕 세로 그라데이션 (위 → 가운데 → 아래)
  static const List<Color> seaGradient = [
    Color(0xFF0B2147),
    Color(0xFF071A33),
    Color(0xFF030B18),
  ];
  static const List<double> seaGradientStops = [0, 0.55, 1];
  static const Duration waveCycle = Duration(seconds: 12);
  static const Duration colorFade = Duration(milliseconds: 700);
  static const Duration textFade = Duration(milliseconds: 400);
  // 글자 크기 = 화면 짧은 변 × 비율 (작은·큰 화면 모두 맞게 제한)
  static const double fontRatio = 0.055;
  static const double minFontSize = 22;
  static const double maxFontSize = 72;
  static const double textPaddingRatio = 0.08;

  static Color colorFor(int step) => glowColors[step % glowColors.length];

  @override
  State<FocusModeScreen> createState() => _FocusModeScreenState();
}

class _FocusModeScreenState extends State<FocusModeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: FocusModeScreen.waveCycle,
  )..repeat();
  final FocusNode _focusNode = FocusNode();
  int _step = 0;

  @override
  void initState() {
    super.initState();
    // 리스트 입력칸 등 다른 곳에 초점이 있어도 Enter·Esc가 먹도록
    // 초점과 상관없는 전역 키 처리기를 쓴다 (2026-12-06 사용자 지시).
    HardwareKeyboard.instance.addHandler(_onKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _wave.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _next() {
    if (_step >= widget.steps.length - 1) {
      widget.onFinish();
      return;
    }
    setState(() => _step++);
  }

  /// true = 처리함(다른 곳으로 보내지 않음).
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return true;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _next(); // 마우스 클릭과 같은 동작
    } else if (key == LogicalKeyboardKey.escape) {
      widget.onFinish();
    }
    // 집중모드 중에는 다른 키(카운터 단축키 등)가 메인 화면으로 가지 않게 막는다.
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final color = FocusModeScreen.colorFor(_step);
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: LayoutBuilder(
          builder: (context, box) {
            final fontSize = (box.biggest.shortestSide *
                    FocusModeScreen.fontRatio)
                .clamp(FocusModeScreen.minFontSize, FocusModeScreen.maxFontSize);
            return TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: color),
              duration: FocusModeScreen.colorFade,
              builder: (context, c, _) {
                final base = c ?? color;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _DeepSeaPainter(_wave, base),
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(
                          box.biggest.shortestSide *
                              FocusModeScreen.textPaddingRatio,
                        ),
                        child: AnimatedSwitcher(
                          duration: FocusModeScreen.textFade,
                          child: Text(
                            widget.steps[_step],
                            key: ValueKey(_step),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: FocusModeScreen.textColor,
                              fontSize: fontSize,
                              fontWeight: FontWeight.bold,
                              height: 1.5,
                              shadows: [
                                Shadow(color: base, blurRadius: 18),
                                Shadow(color: base, blurRadius: 36),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// '깊은 바다' 배경 (Figma "Flow 집중모드 배경 3안" A안을 화면 비율로 옮김).
/// 바탕 그라데이션 + 흐린 빛 3개(느리게 떠다님) + 아래 큰 타원 물결선 3줄.
class _DeepSeaPainter extends CustomPainter {
  final Animation<double> anim;
  final Color glow;

  _DeepSeaPainter(this.anim, this.glow) : super(repaint: anim);

  /// 흐린 빛: (가운데 x, 가운데 y, 폭, 높이) = 화면 비율, 색, 불투명도
  static const List<(double, double, double, double, Color, double)> blobs = [
    (0.19, 0.97, 0.75, 0.78, Color(0xFF1E6FB8), 0.35),
    (0.875, 1.0, 0.75, 0.67, Color(0xFF13A3B8), 0.25),
    (0.53, -0.03, 0.44, 0.5, Color(0xFF3A5BD9), 0.18),
  ];
  static const double blobBlurRatio = 0.09; // 빛 번짐 = 짧은 변 × 비율
  static const double blobDriftRatio = 0.04; // 빛이 떠다니는 폭
  static const double glowBlobOpacity = 0.12; // 글 빛 색을 가운데에 살짝
  static const double glowBlobRatio = 0.45;
  static const Color lineColor = Color(0xFF7FD8FF);
  static const int lineCount = 3;
  static const double lineWidth = 2;
  static const double lineTopRatio = 0.62;
  static const double lineGapRatio = 0.078;
  static const double lineDriftRatio = 0.012;
  static const double lineOpacity = 0.10;
  static const double lineOpacityStep = 0.025;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = anim.value * 2 * math.pi;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: FocusModeScreen.seaGradient,
          stops: FocusModeScreen.seaGradientStops,
        ).createShader(rect),
    );
    final short = size.shortestSide;
    final blur = MaskFilter.blur(BlurStyle.normal, short * blobBlurRatio);
    final drift = short * blobDriftRatio;
    final paint = Paint()..maskFilter = blur;
    for (int i = 0; i < blobs.length; i++) {
      final (cx, cy, w, h, color, opacity) = blobs[i];
      final center = Offset(
        size.width * cx + math.sin(t + i * 2.1) * drift,
        size.height * cy + math.cos(t + i * 1.7) * drift,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: center, width: size.width * w, height: size.height * h),
        paint..color = color.withValues(alpha: opacity),
      );
    }
    canvas.drawCircle(
      size.center(Offset.zero),
      short * glowBlobRatio,
      paint..color = glow.withValues(alpha: glowBlobOpacity),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth;
    for (int i = 0; i < lineCount; i++) {
      final top = size.height * (lineTopRatio + lineGapRatio * i) +
          math.sin(t + i * 1.3) * size.height * lineDriftRatio;
      canvas.drawOval(
        Rect.fromLTWH(-size.width * 0.3125, top, size.width * 1.625,
            size.height * 0.78),
        line
          ..color = lineColor.withValues(
              alpha: lineOpacity - lineOpacityStep * i),
      );
    }
  }

  @override
  bool shouldRepaint(_DeepSeaPainter old) => old.glow != glow;
}
