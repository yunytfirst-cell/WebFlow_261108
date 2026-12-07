import 'package:flutter/material.dart';
import 'clay_button.dart';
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
  final double screenMaxWidth;  // [추가] 전체 화면 너비

  /// 타이머가 흐른 비율(0~1). 재생 버튼 안에 이만큼 물이 찬다(WaterFillButton, v1.14.7).
  final double progress;

  /// 재생 버튼만 키우는 배율 (Trip 모드 = [tripPlayScale], 나머지 1).
  final double playScale;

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
  });

  /// Trip 모드 재생 버튼 배율 (2026-12-07 사용자 지시 "아이콘 1.5배", v1.14.7).
  static const double tripPlayScale = 1.5;

  /// 하단 버튼 크기 배율 (2026-12-07, 예전 크기의 1/2).
  static const double sizeScale = 0.5;

  @override
  Widget build(BuildContext context) {
    // [규격 설정] 버튼의 최소/최대 사이즈 제한
    const double minBtnSize = 45.0;
    const double maxBtnSize = 90.0;
    
    // 가로/세로 비율을 고려한 기준 사이즈 계산
    // 가로의 15% 또는 세로의 10% 중 작은 쪽을 선택하여 깨짐 방지
    double baseSize = (screenMaxWidth * 0.15 < screenMaxHeight * 0.10) 
        ? screenMaxWidth * 0.15 
        : screenMaxHeight * 0.10;

    // 최종 버튼 사이즈 결정 (제한 범위 적용)
    // 2026-12-07 사용자 지시 "하단 아이콘 지금의 1/2": 버튼·높이·간격 모두 sizeScale 배
    double buttonSize = baseSize.clamp(minBtnSize, maxBtnSize) * sizeScale;

    // 컨테이너 높이는 버튼 크기에 비례하여 결정 (예전 최소 65, 최대 150의 sizeScale 배)
    double containerHeight = (buttonSize * 1.5).clamp(65.0 * sizeScale, 150.0 * sizeScale);
    final double playSize = buttonSize * playScale;
    if (containerHeight < playSize) containerHeight = playSize;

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
              ClayButton(
                icon: Icons.replay_circle_filled,
                baseColor: theme.backgroundColor.withAlpha(90),
                size: buttonSize * 0.8, // 보조 버튼
                isCircle: true,
                onPressed: onReset,
                tooltip: "초기화",
                textColor: theme.textColor,
              ),
              const SizedBox(width: 30 * sizeScale),
              WaterFillButton(
                progress: progress,
                isRunning: isRunning,
                size: playSize, // 메인 버튼 (물 차오르기)
                onPressed: onToggle,
                // v1.14.9 사용자 지시: 재생 중에도 원 안 배경은 그대로, 물 색만 차오른다
                // (예전엔 재생 중 accentColor로 바꿨다 — 쓰지 않는다)
                baseColor: theme.primaryColor.withAlpha(90),
                iconColor: theme.textColor,
                tooltip: isRunning ? "일시정지" : "시작",
              ),
              const SizedBox(width: 30 * sizeScale),
              ClayButton(
                icon: isAlarmOn ? Icons.volume_up : Icons.volume_off,
                baseColor: isAlarmOn ? theme.primaryColor.withAlpha(90) : theme.backgroundColor.withAlpha(90),
                size: buttonSize * 0.8, // 보조 버튼
                isCircle: true,
                onPressed: onToggleSound,
                tooltip: "사운드 토글",
                textColor: theme.textColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
