import 'package:flutter/material.dart';
import '../models/design_theme.dart';
import 'clay_button.dart';
import 'dim_when_playing.dart';

/// 전체 화면 켜기/끄기 버튼 (v1.17.1 사용자 지시 "전체화면 아이콘 및 기능", 그림: 영상 플레이어 오른쪽 아래 ⛶).
/// 왼쪽 컨트롤 아이콘과 같은 원형 유리 버튼·같은 크기. 재생 중에는 하단 아이콘처럼 흐리고 마우스를 올리면 밝다.
class FullScreenButton extends StatelessWidget {
  final bool fullScreen;
  final bool playing;
  final double size;
  final AppThemeData theme;
  final VoidCallback onPressed;

  const FullScreenButton({
    super.key,
    required this.fullScreen,
    required this.playing,
    required this.size,
    required this.theme,
    required this.onPressed,
  });

  static const String enterTooltip = '전체 화면 (F11)';
  static const String exitTooltip = '전체 화면 끝내기 (Esc)';

  @override
  Widget build(BuildContext context) {
    return DimWhenPlaying(
      dim: playing,
      child: ClayButton(
        key: const ValueKey('fullScreenButton'),
        icon: fullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
        onPressed: onPressed,
        tooltip: fullScreen ? exitTooltip : enterTooltip,
        size: size,
        baseColor: theme.primaryColor,
        isCircle: true,
        textColor: theme.textColor,
      ),
    );
  }
}
