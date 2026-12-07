import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'clay_button.dart';
import 'dim_when_playing.dart';

/// 재생 버튼 — 물 차오르기 (2026-12-07 사용자 지시, v1.14.7 → v1.14.8).
/// 예전 재생 버튼(유리 ClayButton, play_circle/pause_circle) 모양 그대로 두고,
/// 타이머가 흐른 비율 [progress](0~1)만큼 버튼 안에 아래에서부터 물만 채운다.
/// 물 색은 초록 → 노랑 → 빨강으로 바뀐다.
/// v1.14.8 사용자 지시 "외곽 원형 시계 카운터 제외, 전의 버튼으로 복원하고 채우는 것만":
/// 바깥 진행 링과 기포는 없앴다(애니메이션 없음 = 진행이 바뀔 때만 다시 그린다).
class WaterFillButton extends StatelessWidget {
  final double progress;
  final bool isRunning;
  final double size;
  final VoidCallback onPressed;
  final Color baseColor;
  final Color iconColor;
  final String? tooltip;

  /// 버튼 테두리·아이콘 밝기(재생 중 어둡게). 물은 늘 원래 밝기(v1.16.8).
  final double controlOpacity;

  const WaterFillButton({
    super.key,
    required this.progress,
    required this.isRunning,
    required this.size,
    required this.onPressed,
    required this.baseColor,
    required this.iconColor,
    this.tooltip,
    this.controlOpacity = 1,
  });

  /// 물 색 (시작 → 중간 → 끝).
  static const List<Color> waterColors = [
    Color(0xFF22C55E), // 초록
    Color(0xFFEAB308), // 노랑
    Color(0xFFEF4444), // 빨강
  ];

  static const double waterAlpha = 0.85; // 물 투명도 (아래 유리 버튼이 살짝 비침)
  static const double surfaceAlpha = 0.45; // 수면 반사선
  static const double surfaceRatio = 0.02; // 수면 반사선 두께 / 지름
  static const double iconRatio = 0.45; // 아이콘 / 지름 (ClayButton과 같음)
  static const double borderInset = 1.0; // ClayButton 테두리 두께만큼 안쪽에 채운다

  /// 흐른 비율 [p]의 물 색 (세 색 사이를 고르게 섞는다).
  static Color colorAt(double p) {
    final t = p.clamp(0.0, 1.0) * (waterColors.length - 1);
    final i = math.min(t.floor(), waterColors.length - 2);
    return Color.lerp(waterColors[i], waterColors[i + 1], t - i)!;
  }

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final color = colorAt(p);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. 예전 재생 버튼 (아이콘은 물 위에 따로 그린다)
          DimWhenPlaying.fade(controlOpacity, ClayButton(
            baseColor: baseColor,
            size: size,
            isCircle: true,
            onPressed: onPressed,
            tooltip: tooltip,
          )),
          // 2. 아래부터 차오르는 물 — 재생 중에도 어둡게 하지 않는다(v1.16.8)
          if (p > 0)
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(borderInset),
                child: ClipOval(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      widthFactor: 1,
                      heightFactor: p,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: waterAlpha),
                          border: Border(
                            top: BorderSide(
                              color: Colors.white.withValues(alpha: surfaceAlpha),
                              width: math.max(1.0, size * surfaceRatio),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // 3. 예전 아이콘
          IgnorePointer(
            child: DimWhenPlaying.fade(controlOpacity, Icon(
              isRunning ? Icons.pause_circle : Icons.play_circle,
              size: size * iconRatio,
              color: iconColor,
            )),
          ),
        ],
      ),
    );
  }
}
