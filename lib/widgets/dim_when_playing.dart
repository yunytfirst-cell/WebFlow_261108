import 'package:flutter/material.dart';

/// 재생 중에는 자식을 은은하게(어둡게) 보여 주고, 마우스를 올리면 원래 밝기로 돌린다.
/// v1.16.6 사용자 지시 "플레이가 되면 하단의 아이콘을 어둡게" + 선택 "35% 밝기, 마우스 올리면 밝게".
/// v1.16.7 사용자 지시 "지금보다 40% 더 어둡게" → 0.35 × 0.6 = 0.21.
/// 고객 관점(flow-design-principles 제1원칙): 집중 중에는 조작 버튼이 눈을 끌지 않게 물러난다.
/// 버튼은 어두울 때도 그대로 눌린다.
class DimWhenPlaying extends StatefulWidget {
  final bool dim;
  final Widget? child;

  /// 지금 어둡게 할지(재생 중 && 마우스 밖)를 자식에게 넘겨 일부만 어둡게 할 때
  /// (v1.16.8: 재생 버튼 안 물은 밝게 둔다, v1.16.9: Daily 박스 바탕 25%·글자 80%).
  final Widget Function(BuildContext context, bool dimmed)? builder;

  const DimWhenPlaying({super.key, required this.dim, required Widget this.child})
      : builder = null;

  const DimWhenPlaying.builder({
    super.key,
    required this.dim,
    required Widget Function(BuildContext context, bool dimmed) this.builder,
  }) : child = null;

  /// [opacity]로 부드럽게 바꾸는 공용 래퍼 (builder로 받은 밝기를 버튼마다 적용할 때).
  static Widget fade(double opacity, Widget child) => AnimatedOpacity(
        opacity: opacity,
        duration: fadeDuration,
        curve: Curves.easeOutCubic,
        child: child,
      );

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
    final dimmed = widget.dim && !_hover;
    final opacity = dimmed ? DimWhenPlaying.dimOpacity : 1.0;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: widget.builder != null
          ? widget.builder!(context, dimmed)
          : DimWhenPlaying.fade(opacity, widget.child!),
    );
  }
}
