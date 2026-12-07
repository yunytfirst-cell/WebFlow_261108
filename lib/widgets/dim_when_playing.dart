import 'package:flutter/material.dart';

/// 재생 중에는 자식을 은은하게(어둡게) 보여 주고, 마우스를 올리면 원래 밝기로 돌린다.
/// v1.16.6 사용자 지시 "플레이가 되면 하단의 아이콘을 어둡게" + 선택 "35% 밝기, 마우스 올리면 밝게".
/// v1.16.7 사용자 지시 "지금보다 40% 더 어둡게" → 0.35 × 0.6 = 0.21.
/// 고객 관점(flow-design-principles 제1원칙): 집중 중에는 조작 버튼이 눈을 끌지 않게 물러난다.
/// 버튼은 어두울 때도 그대로 눌린다.
class DimWhenPlaying extends StatefulWidget {
  final bool dim;
  final Widget child;

  const DimWhenPlaying({super.key, required this.dim, required this.child});

  /// 재생 중 밝기
  static const double dimOpacity = 0.21;

  /// 밝기가 바뀌는 시간
  static const Duration fadeDuration = Duration(milliseconds: 300);

  @override
  State<DimWhenPlaying> createState() => _DimWhenPlayingState();
}

class _DimWhenPlayingState extends State<DimWhenPlaying> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedOpacity(
        opacity: widget.dim && !_hover ? DimWhenPlaying.dimOpacity : 1.0,
        duration: DimWhenPlaying.fadeDuration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
