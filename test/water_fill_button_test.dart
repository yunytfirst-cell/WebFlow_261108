import 'package:flow/models/design_theme.dart';
import 'package:flow/widgets/set_group.dart';
import 'package:flow/widgets/water_fill_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('물 색: 초록 → 노랑 → 빨강', () {
    expect(WaterFillButton.colorAt(0), WaterFillButton.waterColors[0]);
    expect(WaterFillButton.colorAt(0.5), WaterFillButton.waterColors[1]);
    expect(WaterFillButton.colorAt(1), WaterFillButton.waterColors[2]);
    expect(WaterFillButton.colorAt(2), WaterFillButton.waterColors[2]);
  });

  Future<void> pumpGroup(WidgetTester tester,
      {required bool running, double playScale = 1, VoidCallback? onToggle}) {
    return tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SetGroup(
          isRunning: running,
          onToggle: onToggle ?? () {},
          onReset: () {},
          isAlarmOn: false,
          onToggleSound: () {},
          theme: AppThemeData.getTheme(AppThemeMode.values.first),
          screenMaxHeight: 800,
          screenMaxWidth: 1000,
          progress: 0.4,
          playScale: playScale,
        ),
      ),
    ));
  }

  testWidgets('재생 버튼은 물 차오르기 버튼이고 누르면 onToggle', (tester) async {
    var taps = 0;
    await pumpGroup(tester, running: false, onToggle: () => taps++);
    expect(find.byType(WaterFillButton), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    await tester.tap(find.byType(WaterFillButton));
    expect(taps, 1);
  });

  testWidgets('재생 중이면 일시정지 아이콘 (기포 애니메이션)', (tester) async {
    await pumpGroup(tester, running: true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    await tester.pumpWidget(const SizedBox()); // 애니메이션 정리
  });

  testWidgets('Trip 배율이면 재생 버튼이 1.5배', (tester) async {
    await pumpGroup(tester, running: false);
    final normal = tester.widget<WaterFillButton>(find.byType(WaterFillButton)).size;
    await pumpGroup(tester, running: false, playScale: SetGroup.tripPlayScale);
    final trip = tester.widget<WaterFillButton>(find.byType(WaterFillButton)).size;
    expect(trip, closeTo(normal * 1.5, 0.001));
  });
}
