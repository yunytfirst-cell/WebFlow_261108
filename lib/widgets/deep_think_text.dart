import 'package:flutter/material.dart';

/// "Deep Think 3Hour" 문구 — '3H'만 빨강 (v1.20.0 사용자 지시
/// "원 안 시간 카운트 위쪽에 Deep Think 3Hour, 액자모드 Daily 박스 밑에 2027 Deep Think 3Hour, 3H 빨간색").
/// 보통 모드 시계(ClockDisplay)와 Trip 모드 상단(TopBar)이 함께 쓴다.
class DeepThinkText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const DeepThinkText(this.text, {super.key, required this.style});

  /// 시계 원 안 문구, Trip 모드 Daily 박스 아래 문구
  static const String clockText = 'Deep Think 3Hour';
  static const String tripText = '2027 Deep Think 3Hour';

  /// 빨강으로 칠하는 글자와 색
  static const String highlight = '3H';
  static const Color highlightColor = Colors.redAccent;

  @override
  Widget build(BuildContext context) {
    final i = text.indexOf(highlight);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        i < 0
            ? TextSpan(text: text)
            : TextSpan(
                children: [
                  TextSpan(text: text.substring(0, i)),
                  TextSpan(
                    text: highlight,
                    style: const TextStyle(color: highlightColor),
                  ),
                  TextSpan(text: text.substring(i + highlight.length)),
                ],
              ),
        style: style,
        maxLines: 1,
      ),
    );
  }
}
