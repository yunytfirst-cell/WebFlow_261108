import 'package:flutter/material.dart';

import '../services/run_counter_service.dart';

class RunCounterPanel extends StatefulWidget {
  const RunCounterPanel({
    required this.runRecords,
    required this.onRecordsChanged,
    this.savedDate,
    this.enabled = true,
    super.key,
  });

  final Map<String, int> runRecords;
  final VoidCallback onRecordsChanged;

  /// 열린 리스트 파일을 마지막으로 저장한 날짜 (2026-11-26 사용자 지시). 저장하면 오늘이 된다.
  /// 열린 파일이 없으면 null이고 날짜를 보이지 않는다.
  final DateTime? savedDate;

  /// 화살표를 누를 수 있는지 (2026-11-26 사용자 지시: 리스트 내용이 없거나 불러온 파일이 없으면 멈춤).
  final bool enabled;

  /// 화살표를 누를 수 없을 때의 툴팁
  static const disabledTooltip = '리스트 파일을 불러오거나 저장한 뒤 쓸 수 있습니다';

  /// 멈춘 화살표의 흐림 정도
  static const disabledOpacity = 0.3;

  @override
  State<RunCounterPanel> createState() => _RunCounterPanelState();
}

class _RunCounterPanelState extends State<RunCounterPanel> {
  int get _todayCount => widget.runRecords[RunCounterService.todayKey()] ?? 0;
  int get _totalCount => RunCounterService.total(widget.runRecords);

  void _changeRunCount(int delta) {
    if (!widget.enabled) return;
    final next = (_todayCount + delta).clamp(0, RunCounterService.maxCount);
    if (next == _todayCount) return;
    setState(() {
      widget.runRecords[RunCounterService.todayKey()] = next;
    });
    widget.onRecordsChanged();
  }

  // 2026-11-24 사용자 지시: 작은 박스 (2026-11-30부터 기간 박스 윗칸 왼쪽). `실행` → (저장 날짜) → `누적 N` → 위/아래 화살표(세로).
  // 폭 맞춤은 부모(기간 박스 윗칸의 FittedBox)가 하므로 여기서는 고정 크기로만 그린다.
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
          // "오늘 실행 N" 대신 "실행" 글자만 둔다. 화살표 결과는 누적 숫자로 보인다.
          const Text(
            '실행',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(width: 8),
          // 2026-11-26 사용자 지시: 누적을 감싸던 배지 박스를 없애고 `실행 MM.dd 누적 N` 한 줄로 둔다.
          if (widget.savedDate != null) ...[
            Text(
              RunCounterService.shortDate(widget.savedDate!),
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
                const TextSpan(
                  text: '누적 ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextSpan(
                  text: '$_totalCount',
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
                tooltip: '오늘 실행 횟수 늘리기',
                icon: Icons.keyboard_arrow_up,
                color: Colors.amberAccent,
                onPressed: () => _changeRunCount(1),
              ),
              _arrowButton(
                tooltip: '오늘 실행 횟수 줄이기',
                icon: Icons.keyboard_arrow_down,
                color: Colors.white54,
                onPressed: () => _changeRunCount(-1),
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
    final enabled = widget.enabled;
    return Tooltip(
      message: enabled ? tooltip : RunCounterPanel.disabledTooltip,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          width: 28,
          height: 18,
          child: Icon(
            icon,
            color: enabled
                ? color
                : color.withValues(alpha: RunCounterPanel.disabledOpacity),
            size: 20,
          ),
        ),
      ),
    );
  }
}
