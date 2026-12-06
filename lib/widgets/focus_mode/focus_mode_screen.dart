import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'focus_mode_steps.dart';

/// 전체화면 집중모드 화면 (2026-12-06 사용자 지시).
/// 엔터·클릭·터치마다 다음 글로 넘어가고, 마지막 글 다음에 누르면 [onFinish]를 부른다.
/// Esc를 누르면 중간에 끝난다. 배경은 일렁이는 네온 물결이고, 글마다 기본 색이 바뀐다.
class FocusModeScreen extends StatefulWidget {
  final VoidCallback onFinish;
  final List<String> steps;

  const FocusModeScreen({
    super.key,
    required this.onFinish,
    this.steps = focusModeSteps,
  });

  /// 글마다 돌아가며 쓰는 네온 기본 색
  static const List<Color> neonColors = [
    Color(0xFF00E5FF),
    Color(0xFFFF2BD6),
    Color(0xFF76FF03),
    Color(0xFFFF9100),
    Color(0xFF7C4DFF),
    Color(0xFFFFEA00),
    Color(0xFFFF1744),
  ];
  static const Color screenBackground = Color(0xFF05050A);
  static const Duration waveCycle = Duration(seconds: 6);
  static const Duration colorFade = Duration(milliseconds: 700);
  static const Duration textFade = Duration(milliseconds: 400);
  static const int waveCount = 4;
  // 글자 크기 = 화면 짧은 변 × 비율 (작은·큰 화면 모두 맞게 제한)
  static const double fontRatio = 0.055;
  static const double minFontSize = 22;
  static const double maxFontSize = 72;
  static const double textPaddingRatio = 0.08;

  static Color colorFor(int step) => neonColors[step % neonColors.length];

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
                    const ColoredBox(color: FocusModeScreen.screenBackground),
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _NeonWavePainter(_wave, base),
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
                              color: Colors.white,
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

/// 화면 가로로 흐르는 네온 물결 여러 줄 (빛 번짐 + 가운데 밝은 선)
class _NeonWavePainter extends CustomPainter {
  final Animation<double> anim;
  final Color base;

  _NeonWavePainter(this.anim, this.base) : super(repaint: anim);

  static const double glowWidth = 14;
  static const double glowBlur = 16;
  static const double coreWidth = 2.5;
  static const double amplitudeRatio = 0.07;
  static const double waveLengths = 1.5;
  static const double step = 8;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = anim.value * 2 * math.pi;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = glowWidth
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, glowBlur);
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = coreWidth;
    for (int i = 0; i < FocusModeScreen.waveCount; i++) {
      final baseY = size.height * (0.2 + 0.2 * i);
      final amp = size.height * amplitudeRatio * (1 + 0.3 * math.sin(t + i));
      final phase = t * (i.isEven ? 1 : -1) + i * 1.3;
      final path = Path();
      for (double x = 0; x <= size.width + step; x += step) {
        final y = baseY +
            math.sin(x / size.width * 2 * math.pi * waveLengths + phase) * amp;
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      final alpha = 0.35 + 0.25 * (0.5 + 0.5 * math.sin(t * 2 + i));
      canvas.drawPath(path, glow..color = base.withValues(alpha: alpha));
      canvas.drawPath(path, core..color = base.withValues(alpha: alpha + 0.3));
    }
  }

  @override
  bool shouldRepaint(_NeonWavePainter old) => old.base != base;
}
