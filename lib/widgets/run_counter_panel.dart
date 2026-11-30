import 'package:flutter/material.dart';

import '../services/run_counter_service.dart';
import 'counter_box.dart';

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

  /// 누적 숫자가 바뀐 채 마지막으로 저장된 날짜 (2026-11-30 사용자 지시: 숫자가 그대로면 저장해도 안 바뀜).
  /// 없으면 null이고 날짜를 보이지 않는다.
  final DateTime? savedDate;

  /// 화살표를 누를 수 있는지 (2026-11-26 사용자 지시: 리스트 내용이 없거나 불러온 파일이 없으면 멈춤).
  final bool enabled;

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

  // 모양은 공용 CounterBox. 오늘 횟수는 숨기고 화살표 결과는 누적 숫자로 보인다.
  @override
  Widget build(BuildContext context) => CounterBox(
    label: '실행',
    valueLabel: '누적 ',
    value: _totalCount,
    savedDate: widget.savedDate,
    enabled: widget.enabled,
    upTooltip: '오늘 실행 횟수 늘리기',
    downTooltip: '오늘 실행 횟수 줄이기',
    onChange: _changeRunCount,
  );
}
