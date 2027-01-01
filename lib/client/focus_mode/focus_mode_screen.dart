import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../common/focus_mode_steps.dart';
import 'focus_sea_theme.dart';

/// 전체화면 집중모드 화면 (2026-12-06 사용자 지시).
/// 엔터·클릭·터치마다 다음 글로 넘어가고, 마지막 글 다음에 누르면 [onFinish]를 부른다.
/// Esc를 누르면 중간에 끝난다. 배경은 '깊은 바다'(Figma A안): 어두운 그라데이션 위로 흐린 빛이
/// 떠다니고 사인 물결 무늬와 아래 물결선이 흐른다(6초 주기). 넘길 때마다 [seaThemes] 다음 색으로 바뀐다.
class FocusModeScreen extends StatefulWidget {
  final VoidCallback onFinish;
  final List<String> steps;

  const FocusModeScreen({
    super.key,
    required this.onFinish,
    this.steps = focusModeSteps,
  });

  static const Color textColor = Color(0xFFEAF6FF);
  static const List<double> seaGradientStops = [0, 0.55, 1];
  static const Duration waveCycle = Duration(seconds: 6);
  static const Duration colorFade = Duration(milliseconds: 700);
  static const Duration textFade = Duration(milliseconds: 400);
  // 글자 크기 = 화면 짧은 변 × 비율 (작은·큰 화면 모두 맞게 제한)
  static const double fontRatio = 0.055;
  static const double minFontSize = 22;
  static const double maxFontSize = 72;
  static const double textPaddingRatio = 0.08;

  /// 글(단계)마다 쓰는 배경 테마
  static SeaTheme themeFor(int step) => seaThemes[step % seaThemes.length];
  static Color colorFor(int step) => themeFor(step).glow;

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
    final theme = FocusModeScreen.themeFor(_step);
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
            return TweenAnimationBuilder<SeaTheme>(
              tween: SeaThemeTween(end: theme),
              duration: FocusModeScreen.colorFade,
              builder: (context, t, _) {
                final base = t.glow;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _DeepSeaPainter(_wave, t),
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
/// 바탕 그라데이션 + 흐린 빛 3개(떠다님) + 사인 물결 무늬 + 아래 큰 타원 물결선 3줄. 색은 [SeaTheme].
class _DeepSeaPainter extends CustomPainter {
  final Animation<double> anim;
  final SeaTheme theme;

  _DeepSeaPainter(this.anim, this.theme) : super(repaint: anim);

  /// 흐린 빛: (가운데 x, 가운데 y, 폭, 높이) = 화면 비율, 불투명도 (색은 theme.blobs)
  static const List<(double, double, double, double, double)> blobs = [
    (0.19, 0.97, 0.75, 0.78, 0.35),
    (0.875, 1.0, 0.75, 0.67, 0.25),
    (0.53, -0.03, 0.44, 0.5, 0.18),
  ];
  static const double blobBlurRatio = 0.09; // 빛 번짐 = 짧은 변 × 비율
  static const double blobDriftRatio = 0.05; // 빛이 떠다니는 폭
  static const double glowBlobOpacity = 0.12; // 글 빛 색을 가운데에 살짝
  static const double glowBlobRatio = 0.45;
  // 아래 큰 타원 물결선
  static const int lineCount = 3;
  static const double lineWidth = 2;
  static const double lineTopRatio = 0.62;
  static const double lineGapRatio = 0.078;
  static const double lineDriftRatio = 0.015;
  static const double lineOpacity = 0.14;
  static const double lineOpacityStep = 0.03;
  // 사인 물결 무늬 (2026-12-06 사용자 지시 "물결 무늬 추가")
  static const int waveCount = 5;
  static const double waveTopRatio = 0.18;
  static const double waveGapRatio = 0.16;
  static const double waveAmplitudeRatio = 0.035;
  static const double waveLengths = 1.2;
  static const double waveGlowWidth = 10;
  static const double waveGlowBlur = 12;
  static const double waveGlowOpacity = 0.14;
  static const double waveCoreWidth = 1.5;
  static const double waveCoreOpacity = 0.30;
  static const double waveStep = 10;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = anim.value * 2 * math.pi;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: theme.gradient,
          stops: FocusModeScreen.seaGradientStops,
        ).createShader(rect),
    );
    final short = size.shortestSide;
    final drift = short * blobDriftRatio;
    final paint = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, short * blobBlurRatio);
    for (int i = 0; i < blobs.length; i++) {
      final (cx, cy, w, h, opacity) = blobs[i];
      final center = Offset(
        size.width * cx + math.sin(t + i * 2.1) * drift,
        size.height * cy + math.cos(t + i * 1.7) * drift,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: center, width: size.width * w, height: size.height * h),
        paint..color = theme.blobs[i].withValues(alpha: opacity),
      );
    }
    canvas.drawCircle(
      size.center(Offset.zero),
      short * glowBlobRatio,
      paint..color = theme.glow.withValues(alpha: glowBlobOpacity),
    );
    _paintWaves(canvas, size, t);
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
          ..color = theme.line
              .withValues(alpha: lineOpacity - lineOpacityStep * i),
      );
    }
  }

  /// 화면 가로로 흐르는 사인 물결 (빛 번짐 + 가는 선), 줄마다 방향이 엇갈린다.
  void _paintWaves(Canvas canvas, Size size, double t) {
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = waveGlowWidth
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, waveGlowBlur)
      ..color = theme.line.withValues(alpha: waveGlowOpacity);
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = waveCoreWidth
      ..color = theme.line.withValues(alpha: waveCoreOpacity);
    for (int i = 0; i < waveCount; i++) {
      final baseY = size.height * (waveTopRatio + waveGapRatio * i);
      final amp =
          size.height * waveAmplitudeRatio * (1 + 0.3 * math.sin(t + i));
      final phase = t * (i.isEven ? 1 : -1) + i * 1.3;
      final path = Path();
      for (double x = 0; x <= size.width + waveStep; x += waveStep) {
        final y = baseY +
            math.sin(x / size.width * 2 * math.pi * waveLengths + phase) * amp;
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, glow);
      canvas.drawPath(path, core);
    }
  }

  @override
  bool shouldRepaint(_DeepSeaPainter old) => old.theme != theme;
}
