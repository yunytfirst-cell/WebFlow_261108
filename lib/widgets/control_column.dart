import 'package:flutter/material.dart';
import 'clay_button.dart';
import 'dim_when_playing.dart';
import '../models/design_theme.dart';

/// 메인 화면 컨트롤 아이콘 (2026-12-07 사용자 지시, 모든 모드):
/// 예전 상단 가로 줄을 화면 왼쪽 **세로 한 줄**로 바꿨다. 화면 맨 위 첫 번째 자리이고,
/// main.dart가 `Row[ControlColumn, 나머지 화면]`으로 둬서 다른 요소와 겹치지 않는다.
/// 순서: − 접기 · Daily · 알아차림 · 모드 ‖ 간격 ‖ 테마 · 메모 · 끝장 리스트 · 설정.
/// 창이 낮으면 FittedBox로 전체를 줄인다(오토레이아웃).
class ControlColumn extends StatefulWidget {
  final VoidCallback? onDailyPressed;
  final VoidCallback? onMemoPressed;
  final VoidCallback? onToggleSiderbar;
  final VoidCallback? onToggleAwarenessSidebar;
  final VoidCallback? onSettingsPressed;
  final VoidCallback? onToggleTheme;
  final VoidCallback onToggleDisplayMode;
  final String currentModeName;
  final AppThemeData theme;

  /// 버튼 지름(화면에 그려지는 크기). [iconSizeFor]로 정한다.
  final double iconSize;

  /// 접기 버튼 가운데가 열 아래 끝에서 떨어진 거리. 주면 그 높이에 맞춘다
  /// (v1.16.5 사용자 지시 "접기 버튼을 우측 하단 버튼과 수평 중앙 정렬"). 없으면 아래 여백만큼.
  final double? toggleCenterFromBottom;

  /// 재생 중인지. 재생이 시작되면 펼친 아이콘을 접고, 접기 버튼을 어둡게 한다
  /// (v1.16.6 사용자 지시 "플레이를 하면 리스트가 펼쳐져 있으면 접어라", 선택 "왼쪽 아이콘 줄").
  final bool playing;

  const ControlColumn({
    super.key,
    this.onDailyPressed,
    this.onMemoPressed,
    this.onToggleSiderbar,
    this.onToggleAwarenessSidebar,
    this.onSettingsPressed,
    this.onToggleTheme,
    required this.onToggleDisplayMode,
    required this.currentModeName,
    required this.theme,
    required this.iconSize,
    this.toggleCenterFromBottom,
    this.playing = false,
  });

  /// 버튼 사이 간격 (버튼 지름 대비). 예전 가로 줄 12 / 아이콘 35 ≈ 0.34.
  static const double gapRatio = 0.34;

  /// 열 폭 = 버튼 지름 × 이 값. v1.16.1부터 모든 버튼이 같은 원형이라 지름과 같다.
  static const double widthRatio = 1.0;

  /// 펼칠 때 아이콘이 차례로 나오는 간격(초)과 하나가 나타나는 시간(초).
  /// v1.16.4 사용자 지시 "밑에서부터 일정 시간을 가지고 차례대로 부드럽게 수직으로 밑에서 위로 펼쳐라"
  /// + 선택 "하나당 0.06초 간격".
  static const double staggerSeconds = 0.06;
  static const double itemSeconds = 0.25;

  /// 나타날 때 아래에서 올라오는 거리 (버튼 지름 대비)
  static const double riseRatio = 0.6;

  /// 아이콘 7개가 모두 나오는 데 걸리는 시간
  static Duration get unfoldDuration => Duration(
    milliseconds: ((staggerSeconds * 6 + itemSeconds) * 1000).round(),
  );

  /// 화면 왼쪽·위 여백 (버튼 지름 대비)
  static const double edgeGapRatio = 0.3;

  /// 예전 상단 가로 줄과 같은 크기 규칙: 기준 길이(창 폭·높이) × 0.28 × 2/3, 다시 상부 2/3 배율.
  static double iconSizeFor(Size screen) {
    const double displayScale = 2 / 3;
    final double width = (screen.width / displayScale - 40).clamp(200.0, 800.0);
    final double height = 24.0 + (screen.height * 0.25).clamp(90.0, 165.0);
    final double ref = width < height ? width : height;
    return ref * 0.28 * (2 / 3) * displayScale;
  }

  /// 열이 차지하는 폭(양옆 여백 포함). main.dart가 나머지 화면 폭을 계산할 때 쓴다.
  static double outerWidthFor(double iconSize) =>
      iconSize * widthRatio + iconSize * edgeGapRatio * 2;

  @override
  State<ControlColumn> createState() => _ControlColumnState();
}

class _ControlColumnState extends State<ControlColumn>
    with SingleTickerProviderStateMixin {
  // 2026-11-24 사용자 지시: − 버튼으로 나머지 아이콘을 접고 펼친다 (앱 실행 중에만 기억).
  // 접어도 버튼 자리는 그대로 둬서 − 버튼 위치가 바뀌지 않는다.
  // v1.16.3 사용자 지시 "접기 버튼 밑으로 이동"(선택: 화면 맨 아래 왼쪽): − 버튼은 열 맨 아래.
  // v1.16.4: 아이콘 7개는 접기 버튼 바로 위(아래쪽)에 모여 있고, 펼칠 때 접기 바로 위(설정)부터
  // 0.06초씩 차례로 아래→위로 올라오며 나타난다. 접을 때는 반대로(맨 위 Daily부터) 사라진다.
  // 접어도 자리는 그대로라 접기 버튼 위치가 바뀌지 않는다.
  bool _expanded = true;
  late final AnimationController _unfold = AnimationController(
    vsync: this,
    duration: ControlColumn.unfoldDuration,
    value: 1,
  );

  @override
  void dispose() {
    _unfold.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ControlColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 재생이 시작되는 순간에만 접는다(재생 중에 사용자가 다시 펼치는 것은 막지 않음)
    if (widget.playing && !oldWidget.playing && _expanded) _toggle();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    _expanded ? _unfold.forward() : _unfold.reverse();
  }

  /// 아래에서 [fromBottom]번째(0 = 설정) 아이콘의 펼침 애니메이션.
  Widget _unfoldItem(int fromBottom, Widget child) {
    final total = ControlColumn.staggerSeconds * 6 + ControlColumn.itemSeconds;
    final start = ControlColumn.staggerSeconds * fromBottom / total;
    final end = start + ControlColumn.itemSeconds / total;
    final anim = CurvedAnimation(
      parent: _unfold,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return IgnorePointer(
      ignoring: !_expanded,
      child: AnimatedBuilder(
        animation: anim,
        child: child,
        builder: (context, child) => Opacity(
          opacity: anim.value,
          child: Transform.translate(
            offset: Offset(
              0,
              (1 - anim.value) * widget.iconSize * ControlColumn.riseRatio,
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double s = widget.iconSize;
    final double colWidth = s * ControlColumn.widthRatio;
    final double edge = s * ControlColumn.edgeGapRatio;
    final gap = SizedBox(height: s * ControlColumn.gapRatio);
    final t = widget.theme;

    Widget button(
      IconData icon,
      VoidCallback? onPressed,
      String tooltip,
      Color color,
    ) => ClayButton(
      icon: icon,
      onPressed: onPressed,
      tooltip: tooltip,
      size: s,
      baseColor: color,
      isCircle: true,
      textColor: t.textColor,
    );

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, w) in [
          button(
            Icons.calendar_today_rounded,
            widget.onDailyPressed,
            "Daily 스케줄",
            t.accentColor,
          ),
          gap,
          button(
            Icons.psychology_outlined,
            widget.onToggleAwarenessSidebar,
            "알아차림",
            t.primaryColor,
          ),
          gap,
          // v1.16.1 사용자 지시 "아이콘 모두 같은 원형": 모드 버튼도 아이콘만, 이름은 툴팁
          button(
            Icons.dashboard_customize,
            widget.onToggleDisplayMode,
            "모드: ${widget.currentModeName.toUpperCase()}",
            t.backgroundColor,
          ),
          // v1.16.3 사용자 지시 "리스트 공간 제거": 모드·테마 사이 큰 간격 없이 모두 같은 간격
          gap,
          button(
            Icons.palette_outlined,
            widget.onToggleTheme,
            "테마: ${t.name}",
            t.accentColor,
          ),
          gap,
          button(Icons.edit, widget.onMemoPressed, "메모장", t.primaryColor),
          gap,
          button(
            Icons.app_registration_rounded,
            widget.onToggleSiderbar,
            "끝장 리스트",
            t.backgroundColor,
          ),
          gap,
          button(
            Icons.settings_suggest_rounded,
            widget.onSettingsPressed,
            "설정",
            t.accentColor,
          ),
        ].indexed)
          // 짝수 자리 = 버튼(0,2,…,12), 홀수 = 간격. 아래에서 몇 번째인지로 시작 시점을 정한다.
          i.isEven ? _unfoldItem(6 - i ~/ 2, w) : w,
      ],
    );

    final toggle = button(
      _expanded ? Icons.remove : Icons.add,
      _toggle,
      _expanded ? "컨트롤 접기" : "컨트롤 펼치기",
      t.primaryColor,
    );

    // 아이콘 7개는 아래쪽(접기 버튼 바로 위)에 모은다(창이 낮으면 줄어듦) · 맨 아래: 접기 버튼
    return Padding(
      padding: EdgeInsets.fromLTRB(
        edge,
        edge,
        edge,
        widget.toggleCenterFromBottom == null
            ? edge
            : (widget.toggleCenterFromBottom! - s / 2).clamp(0.0, double.infinity),
      ),
      child: SizedBox(
        width: colWidth,
        child: Column(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.bottomCenter,
                child: SizedBox(width: colWidth, child: column),
              ),
            ),
            gap,
            DimWhenPlaying(dim: widget.playing, child: toggle),
          ],
        ),
      ),
    );
  }
}
