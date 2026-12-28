import 'package:flutter/material.dart';

import '../services/list_period.dart';

/// 리스트 기간 박스 (2026-11-29 사용자 지시, 두 리스트 동일).
/// 사이드바 닫기(X) 줄과 제목 입력칸 사이에 둔다.
///
/// ```
/// ┌──────────────────────────────┐
/// │ 실행:90% 계획:10% [실행 누적]    │  ← 리스트 색 그라데이션, 고정 문구
/// ├──────────────────────────────┤
/// │ 시작날짜 │ 남은일수 │ 끝나는 날짜 │
/// │ [날짜]   │ [D-12]   │ [날짜]     │  ← 시작·끝은 누르면 달력, 길게 누르면 지움
/// └──────────────────────────────┘
/// ```
class ListPeriodBox extends StatelessWidget {
  const ListPeriodBox({
    super.key,
    required this.period,
    required this.accent,
    required this.onChanged,
    this.scale = 1.0,
    this.today,
    this.headerTrailing = const [],
  });

  final ListPeriod period;
  final Color accent;

  /// 시작·끝 날짜를 바꾼 뒤 부른다 ([period]는 이미 바뀌어 있다).
  final VoidCallback onChanged;

  /// 사이드바 오토 레이아웃 배율 (0.7 ~ 1.0).
  final double scale;

  /// 남은 일수 기준일 (테스트용). null이면 오늘.
  final DateTime? today;

  /// 윗칸 문구 뒤에 차례로 넣는 위젯 (실행·누적 박스).
  final List<Widget> headerTrailing;

  static const headerText = '실행 : 90%    계획 : 10%';
  static const startLabel = '시작날짜';
  static const daysLeftLabel = '남은일수';
  static const endLabel = '끝나는 날짜';
  /// 남은일수 글자색 (v1.20.0 사용자 지시 "남은일수 D-day 컬러로 표시(분홍색)", 두 리스트)
  static const Color daysLeftColor = Colors.pinkAccent;
  static const pickTooltip = '눌러서 날짜 고르기 (길게 누르면 지우기)';

  static const double radius = 14;
  static const double borderWidth = 1.5;
  static const double headerGap = 12;
  static const double headerFontSize = 15;
  static const double labelFontSize = 12;
  static const double valueFontSize = 12;
  static const double valueHeight = 26;
  static const double columnGap = 8;
  static const double padding = 8;
  static final DateTime firstPickDate = DateTime(2000);
  static final DateTime lastPickDate = DateTime(2100, 12, 31);

  double _sz(double base) => base * scale;

  Future<void> _pick(BuildContext context, {required bool isStart}) async {
    final now = today ?? DateTime.now();
    final current = isStart ? period.start : period.end;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? (isStart ? now : (period.start ?? now)),
      firstDate: firstPickDate,
      lastDate: lastPickDate,
      helpText: isStart ? startLabel : endLabel,
    );
    if (picked == null) return;
    if (isStart) {
      period.start = picked;
    } else {
      period.end = picked;
    }
    onChanged();
  }

  void _clear({required bool isStart}) {
    if (isStart) {
      if (period.start == null) return;
      period.start = null;
    } else {
      if (period.end == null) return;
      period.end = null;
    }
    onChanged();
  }

  Widget _column(String label, Widget value) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: _sz(labelFontSize),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(height: _sz(4)),
        value,
      ],
    ),
  );

  Widget _valueBox(
    String text, {
    VoidCallback? onTap,
    VoidCallback? onLong,
    Color color = Colors.white,
  }) {
    final box = Container(
      height: _sz(valueHeight),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: _sz(valueFontSize),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
    if (onTap == null) return box;
    return Tooltip(
      message: pickTooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        onLongPress: onLong,
        child: box,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = today ?? DateTime.now();
    final header = Text(
      headerText,
      style: TextStyle(
        color: Colors.white,
        fontSize: _sz(headerFontSize),
        fontWeight: FontWeight.w600,
      ),
    );
    final inner = Radius.circular(radius - borderWidth);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: accent, width: borderWidth),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: _sz(padding),
              vertical: _sz(4),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.only(topLeft: inner, topRight: inner),
              border: Border(
                bottom: BorderSide(color: accent, width: borderWidth),
              ),
              gradient: LinearGradient(
                colors: [
                  accent.withValues(alpha: 0.35),
                  accent.withValues(alpha: 0.6),
                ],
              ),
            ),
            // 한 묶음으로 줄여 좁아도 서로 겹치지 않는다
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  for (final item in headerTrailing) ...[
                    const SizedBox(width: headerGap),
                    item,
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(_sz(padding)),
            child: Row(
              children: [
                _column(
                  startLabel,
                  _valueBox(
                    ListPeriod.dateLabel(period.start),
                    onTap: () => _pick(context, isStart: true),
                    onLong: () => _clear(isStart: true),
                  ),
                ),
                SizedBox(width: _sz(columnGap)),
                _column(
                  daysLeftLabel,
                  _valueBox(period.daysLeftLabel(now), color: daysLeftColor),
                ),
                SizedBox(width: _sz(columnGap)),
                _column(
                  endLabel,
                  _valueBox(
                    ListPeriod.dateLabel(period.end),
                    onTap: () => _pick(context, isStart: false),
                    onLong: () => _clear(isStart: false),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
