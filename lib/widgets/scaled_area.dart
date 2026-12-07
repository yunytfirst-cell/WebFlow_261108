import 'package:flutter/material.dart';

/// 자식을 원래 크기로 배치한 뒤 [scale] 배로 줄여 그린다 (왼쪽 위 기준).
/// 자식은 가로 = 받은 폭 / scale, 세로 = [unscaledHeight]로 배치되고,
/// 이 위젯이 차지하는 높이는 unscaledHeight × scale 이다.
/// 2026-12-07 사용자 지시 "상부 표시부 2/3로 축소": main.dart가 TopBar를 이것으로 감싼다.
/// OverflowBox를 Transform 바깥에 둬야 줄어든 화면 어디를 눌러도 버튼이 눌린다.
class ScaledArea extends StatelessWidget {
  final double scale;
  final double unscaledHeight;
  final Widget child;

  const ScaledArea({
    super.key,
    required this.scale,
    required this.unscaledHeight,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          width: width,
          height: unscaledHeight * scale,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: width / scale,
            maxWidth: width / scale,
            minHeight: unscaledHeight,
            maxHeight: unscaledHeight,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topLeft,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
