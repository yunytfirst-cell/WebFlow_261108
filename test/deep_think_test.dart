import 'package:flow/models/design_theme.dart';
import 'package:flow/services/list_period.dart';
import 'package:flow/widgets/clock_display.dart';
import 'package:flow/widgets/deep_think_text.dart';
import 'package:flow/widgets/list_period_box.dart';
import 'package:flow/widgets/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// v1.20.0: Deep Think 문구('3H'만 빨강)·남은일수 분홍
void main() {
  List<TextSpan> spansOf(WidgetTester t, String text) {
    final rich = t.widgetList<Text>(find.byType(Text)).firstWhere((w) => w.textSpan?.toPlainText() == text);
    return (rich.textSpan! as TextSpan).children!.cast<TextSpan>();
  }

  testWidgets('시계 원 안 시간 위에 Deep Think 3Hour, 3H만 빨강', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ClockDisplay(
          timeString: '01:00:00', isRunning: false, progress: 0,
          glowMessage: '', showMessage: false, theme: AppThemeData.getTheme(AppThemeMode.dark),
        ),
      ),
    ));
    final s = spansOf(t, DeepThinkText.clockText);
    expect(s.map((e) => e.text), ['Deep Think ', '3H', 'our']);
    expect(s[1].style!.color, DeepThinkText.highlightColor);
    expect(t.getCenter(find.byType(DeepThinkText)).dy, lessThan(t.getCenter(find.text('01:00:00')).dy));
  });

  test('Trip 상단 높이에 Deep Think 줄이 더해진다', () {
    double h(bool on) => TopBar.heightFor(800, 900, showDailyScheduleBox: true, showGoalBars: false, showDeepThink: on);
    expect(h(true) - h(false), TopBar.deepThinkHeight + TopBar.deepThinkGap);
  });

  testWidgets('남은일수는 분홍 글자', (t) async {
    final p = ListPeriod()
      ..start = DateTime(2026, 1, 1)
      ..end = DateTime(2026, 1, 13);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListPeriodBox(period: p, accent: Colors.blue, onChanged: () {}, today: DateTime(2026, 1, 1)),
      ),
    ));
    final label = p.daysLeftLabel(DateTime(2026, 1, 1));
    expect(t.widget<Text>(find.text(label)).style!.color, ListPeriodBox.daysLeftColor);
  });
}
