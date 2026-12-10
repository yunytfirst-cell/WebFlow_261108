import 'package:flutter/material.dart';
import '../app_version.dart';
import 'dim_when_playing.dart';

/// 화면 오른쪽 아래(전체 화면 버튼 왼쪽) 버전 표시 `v번호_날짜` (v1.17.2 사용자 지시, Cost Calculator와 같은 방식).
/// 누르면 버전관리.txt가 메모장으로 열린다(폴더는 열지 않음, v1.18.4). 재생 중에는 하단 아이콘처럼 흐리고 마우스를 올리면 밝다.
class VersionLabelButton extends StatelessWidget {
  final bool playing;
  final double fontSize;
  final VoidCallback onPressed;

  /// 이 폭을 넘으면 글자를 줄인다 (하단 소리 버튼과 겹치지 않게, v1.17.2 캡처에서 발견)
  final double maxWidth;

  const VersionLabelButton({
    super.key,
    required this.playing,
    required this.fontSize,
    required this.onPressed,
    this.maxWidth = double.infinity,
  });

  /// 글자색: 앱 바탕은 테마와 상관없이 검정이라(v1.14.4) 밝은 회색으로 고정 (다크 테마 보조 글자색)
  static const Color textColor = Color(0xFFAAB3C1);
  static const String tooltip = '버전관리.txt 열기';

  /// 글자 크기 = 아이콘 지름 × 이 비율 (최소 11px, 디자인 원칙 11장)
  static const double fontRatio = 0.32;
  static double fontSizeFor(double iconSize) =>
      (iconSize * fontRatio).clamp(11.0, 16.0);

  @override
  Widget build(BuildContext context) {
    return DimWhenPlaying(
      dim: playing,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          key: const ValueKey('versionLabel'),
          onTap: onPressed,
          borderRadius: BorderRadius.circular(6),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  appVersionDateLabel,
                  style: TextStyle(
                    color: textColor,
                    fontSize: fontSize,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
