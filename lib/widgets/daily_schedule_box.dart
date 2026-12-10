import 'package:flutter/material.dart';
import '../models/design_theme.dart';
import '../services/daily_schedule_service.dart';
import 'dim_when_playing.dart';

class DailyScheduleBox extends StatelessWidget {
  /// 시계 ':' 깜빡임 (1초 보임 / 1초 숨김)
  static bool colonVisibleAt(DateTime t) => t.second.isEven;

  /// 시작·끝 시간 2줄 글자 크기 (2줄이 박스 높이 64 안에 들어가게)
  static const double timeRangeFontSize = 14;

  final List<String> schedule24h;
  final DateTime currentTime;
  final AppThemeData theme;
  final VoidCallback onClose;
  final VoidCallback? onOpenEditor;
  final double width;

  /// 재생 중 어둡게(마우스 밖). 바탕·테두리·색 칸은 [playingBoxOpacity], 글자는 [playingTextOpacity]
  /// (v1.16.9 사용자 지시 "스케줄도 하단 아이콘과 같이 플레이 시 25% 밝기, 글자는 80%, 마우스 올리면 밝게").
  final bool dimmed;

  /// 재생 중 바탕·테두리·색 칸 밝기 (v1.16.9 0.25 → v1.16.16 사용자 지시 "글자·숫자·× 빼고 배경 지금보다 어둡게", 선택 12%)
  static const double playingBoxOpacity = 0.12;

  /// 재생 중 글자·× 밝기
  static const double playingTextOpacity = 0.8;

  /// 유리 글자 (v1.18.4 사용자 지시 "Daily 표시 숫자·글자 글래스 투명 스타일"): 글자 위쪽은 또렷하고
  /// 아래로 갈수록 [glassBottomAlpha]까지 투명해지며([glassFadeStart]부터), 흰 빛 번짐과 얇은 그림자로 유리 느낌.
  static const double glassBottomAlpha = 0.5, glassFadeStart = 0.3;
  static const double glassGlowAlpha = 0.35, glassGlowBlur = 5;
  static const double glassShadowAlpha = 0.45;

  static List<Shadow> glassShadows(double text) => [
    Shadow(
      color: Colors.white.withValues(alpha: glassGlowAlpha * text),
      blurRadius: glassGlowBlur,
    ),
    Shadow(
      color: Colors.black.withValues(alpha: glassShadowAlpha * text),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
  ];

  /// 글자를 유리처럼: 위 → 아래로 투명해지는 가림막 (글자 색은 그대로라 재생 중 밝기 규칙과 함께 쓴다)
  static Widget glass(Widget child) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (r) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [glassFadeStart, 1],
      colors: [
        Colors.white,
        Colors.white.withValues(alpha: glassBottomAlpha),
      ],
    ).createShader(r),
    child: child,
  );

  const DailyScheduleBox({
    super.key,
    required this.schedule24h,
    required this.currentTime,
    required this.theme,
    required this.onClose,
    this.onOpenEditor,
    required this.width,
    this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    // 0 = 평소, 1 = 재생 중 어둡게. 하단 버튼과 같은 시간·곡선으로 바뀐다.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: dimmed ? 1.0 : 0.0),
      duration: DimWhenPlaying.fadeDuration,
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => _build(
        1 + (playingBoxOpacity - 1) * t,
        1 + (playingTextOpacity - 1) * t,
      ),
    );
  }

  /// [box] = 바탕·테두리·색 칸 밝기 배율, [text] = 글자 밝기 배율
  Widget _build(double box, double text) {
    final Color textColor = theme.textColor.withValues(alpha: text);
    final int currentHour = currentTime.hour;
    final timeRange = DailyScheduleService.getTimeRangeLabels(
      schedule24h,
      currentHour,
    );
    final String scheduleText = DailyScheduleService.getCurrentScheduleText(
      schedule24h,
      currentTime,
    );

    // 리얼 현재시간 (HH:mm). v1.17.0 사용자 지시 "Daily 시계 ':' 깜빡이게": 초가 짝수면 보이고 홀수면 투명
    // (글자 자리는 그대로라 숫자가 흔들리지 않는다). main이 1초마다 currentTime을 새로 넘긴다.
    final String hh = currentTime.hour.toString().padLeft(2, '0');
    final String mm = currentTime.minute.toString().padLeft(2, '0');
    final bool colonOn = colonVisibleAt(currentTime);

    return Container(
      width: width,
      height: 76, // 2배 높이
      clipBehavior: Clip.antiAlias, // 왼쪽 시간 색 칸이 둥근 모서리를 따라 잘리게
      // 테두리는 왼쪽 색 칸 위에 그려야 가려지지 않는다
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.textColor.withValues(alpha: 0.25 * box),
          width: 1.5,
        ),
      ),
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: 0.35 * box),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25 * box),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 2026-11-24 사용자 지시: 현재 시간은 아이콘·감싸는 박스 없이 맨 앞에 두고,
          // 박스 왼쪽 끝부터 시간 글자 끝까지를 색 칸으로 채워 표시한다.
          Container(
            color: theme.accentColor.withValues(alpha: 0.6 * box),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: glass(
                Text.rich(
                  key: const ValueKey('dailyClock'),
                  TextSpan(
                    children: [
                      TextSpan(text: hh),
                      TextSpan(
                        text: ':',
                        style: TextStyle(
                          color: colonOn ? textColor : Colors.transparent,
                        ),
                      ),
                      TextSpan(text: mm),
                    ],
                  ),
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    shadows: glassShadows(text),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double boxWidth = constraints.maxWidth;
                  // 아무리 축소되어도 내부 자식이 찌그러지거나 Overflow되지 않도록 기준 폭을 설정하고 FittedBox로 축소
                  final double referenceWidth = boxWidth < 220.0
                      ? 220.0
                      : boxWidth;

                  return FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: referenceWidth,
                      height: 64,
                      child: Row(
                        children: [
                          // 스케줄 아이콘 & 스케줄 클릭 영역
                          Expanded(
                            child: InkWell(
                              onTap: onOpenEditor,
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Row(
                                  children: [
                                    // 2026-11-24 사용자 지시: 시간 칸 오른쪽 스케줄 아이콘 제거
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.accentColor.withValues(
                                          alpha: 0.35 * box,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      // 2026-11-26 사용자 지시: 2줄로 위 = 시작 시간, 아래 = 끝 시간
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (final label in [
                                            timeRange.start,
                                            timeRange.end,
                                          ])
                                            glass(
                                              Text(
                                                label,
                                                style: TextStyle(
                                                  color: textColor,
                                                  fontSize: timeRangeFontSize,
                                                  height: 1.15,
                                                  fontWeight: FontWeight.bold,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                  shadows: glassShadows(text),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: glass(
                                        Text(
                                          scheduleText,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: textColor,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            shadows: glassShadows(text),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 6),

                          // 닫기 (X) 버튼
                          GestureDetector(
                            onTap: onClose,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: theme.textColor.withValues(
                                  alpha: 0.8 * text,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
