import 'package:flutter/material.dart';
import 'clay_button.dart';
import 'dim_when_playing.dart';
import 'water_fill_button.dart';
import '../models/design_theme.dart';

class SetGroup extends StatelessWidget {
  final bool isRunning;
  final VoidCallback onToggle;
  final VoidCallback onReset;
  final bool isAlarmOn;
  final VoidCallback onToggleSound;
  final AppThemeData theme;
  final double screenMaxHeight; // 전체 화면 높이
  final double screenMaxWidth; // [추가] 전체 화면 너비

  /// 타이머가 흐른 비율(0~1). 재생 버튼 안에 이만큼 물이 찬다(WaterFillButton, v1.14.7).
  final double progress;

  /// 재생 버튼만 키우는 배율 (Trip 모드 = [tripPlayScale], 나머지 1).
  final double playScale;

  /// 리셋·소리 버튼과 재생 버튼 테두리·아이콘 밝기(재생 중 어둡게, v1.16.6).
  /// 재생 버튼 안 물은 이 값을 따르지 않고 늘 밝다(v1.16.8 사용자 지시 "채워지는 표시는 밝게").
  final double controlOpacity;

  const SetGroup({
    super.key,
    required this.isRunning,
    required this.onToggle,
    required this.onReset,
    required this.isAlarmOn,
    required this.onToggleSound,
    required this.theme,
    required this.screenMaxHeight,
    required this.screenMaxWidth, // [추가]
    this.progress = 0,
    this.playScale = 1,
    this.controlOpacity = 1,
  });

  /// Trip 모드 재생 버튼 배율 (2026-12-07 사용자 지시 "아이콘 1.5배", v1.14.7).
  static const double tripPlayScale = 1.5;

  /// 재생 중(흐리게) 재생 버튼 아이콘 색 = 다크 테마 글자색 (v1.17.0 사용자 지적 "다크를 제외하고 플레이 버튼 아이콘이 사라진다").
  /// 원인: 재생 아이콘은 물 위에 따로 그려서 원과 따로 21%로 흐려진다 → 밝은 테마의 어두운 아이콘이
  /// 검정 위에서 거의 투명해져 사라졌다. 리셋·소리는 아이콘이 버튼 안에 있어 함께 흐려지므로 그대로 둔다.
  static const Color dimmedPlayIconColor = Color(0xFFF2F4F8);

  /// 재생 버튼 아이콘 색: 흐릴 때는 [dimmedPlayIconColor], 아니면 테마 글자색.
  static Color playIconColorFor(AppThemeData theme, double controlOpacity) =>
      controlOpacity < 1 ? dimmedPlayIconColor : theme.textColor;

  /// 하단 버튼 크기 배율 (2026-12-07, 예전 크기의 1/2).
  static const double sizeScale = 0.5;

  /// 리셋·소리 버튼 지름. 가로의 15% 또는 세로의 10% 중 작은 값(45~90) × sizeScale.
  static double buttonSizeFor(double screenMaxWidth, double screenMaxHeight) {
    const double minBtnSize = 45.0;
    const double maxBtnSize = 90.0;
    final double baseSize = (screenMaxWidth * 0.15 < screenMaxHeight * 0.10)
        ? screenMaxWidth * 0.15
        : screenMaxHeight * 0.10;
    return baseSize.clamp(minBtnSize, maxBtnSize) * sizeScale;
  }

  /// 버튼 줄 높이. 버튼×1.5(예전 65~150의 sizeScale 배), 재생 버튼이 더 크면 그 크기.
  /// main.dart가 왼쪽 접기 버튼을 이 줄의 가운데 높이에 맞출 때도 쓴다(v1.16.5).
  static double heightFor(
    double screenMaxWidth,
    double screenMaxHeight,
    double playScale,
  ) {
    final double buttonSize = buttonSizeFor(screenMaxWidth, screenMaxHeight);
    final double h = (buttonSize * 1.5).clamp(
      65.0 * sizeScale,
      150.0 * sizeScale,
    );
    final double playSize = buttonSize * playScale;
    return h < playSize ? playSize : h;
  }

  /// 보조 버튼 지름 = 버튼 크기 × 이 비율, 버튼 사이 간격
  static const double subButtonRatio = 0.8;
  static const double buttonGap = 30 * sizeScale;

  /// 리셋~소리 버튼 바깥 끝까지 보이는 폭 (v1.17.2: 오른쪽 아래 버전 표시가 겹치지 않게 main이 쓴다)
  static double visibleWidthFor(
    double screenMaxWidth,
    double screenMaxHeight,
    double playScale,
  ) {
    final double b = buttonSizeFor(screenMaxWidth, screenMaxHeight);
    return b * subButtonRatio * 2 + b * playScale + buttonGap * 2;
  }

  @override
  Widget build(BuildContext context) {
    final double buttonSize = buttonSizeFor(screenMaxWidth, screenMaxHeight);
    final double containerHeight = heightFor(
      screenMaxWidth,
      screenMaxHeight,
      playScale,
    );
    final double playSize = buttonSize * playScale;

    return Center(
      child: Container(
        height: containerHeight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DimWhenPlaying.fade(
                controlOpacity,
                ClayButton(
                  icon: Icons.replay_circle_filled,
                  baseColor: theme.backgroundColor.withAlpha(90),
                  size: buttonSize * subButtonRatio, // 보조 버튼
                  isCircle: true,
                  onPressed: onReset,
                  tooltip: "초기화",
                  textColor: theme.textColor,
                ),
              ),
              const SizedBox(width: buttonGap),
              WaterFillButton(
                progress: progress,
                isRunning: isRunning,
                size: playSize, // 메인 버튼 (물 차오르기)
                onPressed: onToggle,
                // v1.14.9 사용자 지시: 재생 중에도 원 안 배경은 그대로, 물 색만 차오른다
                // (예전엔 재생 중 accentColor로 바꿨다 — 쓰지 않는다)
                baseColor: theme.primaryColor.withAlpha(90),
                iconColor: playIconColorFor(theme, controlOpacity),
                tooltip: isRunning ? "일시정지" : "시작",
                controlOpacity: controlOpacity,
              ),
              const SizedBox(width: buttonGap),
              DimWhenPlaying.fade(
                controlOpacity,
                ClayButton(
                  icon: isAlarmOn ? Icons.volume_up : Icons.volume_off,
                  baseColor: isAlarmOn
                      ? theme.primaryColor.withAlpha(90)
                      : theme.backgroundColor.withAlpha(90),
                  size: buttonSize * subButtonRatio, // 보조 버튼
                  isCircle: true,
                  onPressed: onToggleSound,
                  tooltip: "사운드 토글",
                  textColor: theme.textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
