import 'package:flutter/material.dart';

/// 화면 가장자리에서 서서히 밀려 나오고, 닫으면 서서히 들어가는 패널 (v1.18.4 사용자 지시
/// "끝장 리스트·알아차림 리스트 슬라이드 서서히 밀려나오고, 서서히 들어오는 효과").
/// [show]가 false가 되면 들어가는 움직임이 끝난 뒤 [child]를 뺀다(닫으면 예전처럼 화면에서 없어짐).
class SlidePanel extends StatefulWidget {
  final bool show;

  /// true = 오른쪽 가장자리(끝장 리스트), false = 왼쪽(알아차림 리스트)
  final bool fromRight;
  final Widget child;

  const SlidePanel({
    super.key,
    required this.show,
    required this.fromRight,
    required this.child,
  });

  /// 나오기·들어가기 시간과 곡선 (v1.18.6 사용자 지시 "1초 이상 서서히" → 1.2초·1.0초)
  static const Duration openDuration = Duration(milliseconds: 1200),
      closeDuration = Duration(milliseconds: 1000);
  static const Curve openCurve = Curves.easeOutCubic,
      closeCurve = Curves.easeInCubic;

  @override
  State<SlidePanel> createState() => _SlidePanelState();
}

class _SlidePanelState extends State<SlidePanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SlidePanel.openDuration,
    reverseDuration: SlidePanel.closeDuration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: SlidePanel.openCurve,
    reverseCurve: SlidePanel.closeCurve,
  );

  @override
  void initState() {
    super.initState();
    if (widget.show) _c.forward();
  }

  @override
  void didUpdateWidget(SlidePanel old) {
    super.didUpdateWidget(old);
    if (old.show != widget.show) {
      widget.show ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        if (!widget.show && _c.isDismissed) return const SizedBox.shrink();
        final side = widget.fromRight ? 1.0 : -1.0;
        return FractionalTranslation(
          translation: Offset(side * (1 - _t.value), 0),
          child: Opacity(opacity: _t.value.clamp(0.0, 1.0), child: child),
        );
      },
      child: widget.child,
    );
  }
}
