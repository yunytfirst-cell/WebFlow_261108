import 'package:flutter/material.dart';

import '../services/run_counter_service.dart';

/// 실행 누적·목표수량이 함께 쓰는 작은 카운터 박스 (2026-11-30, 같은 모양 보장).
/// `이름 (입력칸) (저장 날짜) 값이름 숫자 ↑↓` 한 줄, 화살표는 세로.
/// 폭 맞춤은 부모(기간 박스 윗칸의 FittedBox)가 하므로 고정 크기로만 그린다.
class CounterBox extends StatelessWidget {
  const CounterBox({
    super.key,
    required this.label,
    required this.value,
    required this.onChange,
    required this.upTooltip,
    required this.downTooltip,
    this.labelTrailing,
    this.valueLabel = '',
    this.savedDate,
    this.enabled = true,
  });

  final String label;

  /// 이름 바로 뒤에 넣는 위젯 (목표 입력칸)
  final Widget? labelTrailing;

  /// 숫자 바로 앞 글 (예: `누적 `)
  final String valueLabel;
  final int value;

  /// +1 / -1
  final ValueChanged<int> onChange;
  final String upTooltip;
  final String downTooltip;

  /// 숫자가 바뀐 채 마지막으로 저장된 날짜. null이면 날짜를 보이지 않는다.
  final DateTime? savedDate;

  /// false면 화살표가 멈추고 흐려진다.
  final bool enabled;

  /// 화살표를 누를 수 없을 때의 툴팁
  static const disabledTooltip = '리스트 파일을 불러오거나 저장한 뒤 쓸 수 있습니다';

  /// 멈춘 화살표의 흐림 정도
  static const disabledOpacity = 0.3;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(width: 8),
          if (labelTrailing case final child?) ...[
            child,
            const SizedBox(width: 8),
          ],
          if (savedDate case final date?) ...[
            Text(
              RunCounterService.shortDate(date),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: valueLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextSpan(
                  text: '$value',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          // 2026-11-24 사용자 지시: 화살표는 누적 오른쪽에 세로로 쌓는다.
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _arrowButton(
                tooltip: upTooltip,
                icon: Icons.keyboard_arrow_up,
                color: Colors.amberAccent,
                onPressed: () => onChange(1),
              ),
              _arrowButton(
                tooltip: downTooltip,
                icon: Icons.keyboard_arrow_down,
                color: Colors.white54,
                onPressed: () => onChange(-1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _arrowButton({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    // IconButton은 최소 터치 크기 48로 늘어나 박스가 높아지므로 28×18 고정 버튼을 쓴다(세로 2개 = 36).
    return Tooltip(
      message: enabled ? tooltip : disabledTooltip,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          width: 28,
          height: 18,
          child: Icon(
            icon,
            color: enabled ? color : color.withValues(alpha: disabledOpacity),
            size: 20,
          ),
        ),
      ),
    );
  }
}
