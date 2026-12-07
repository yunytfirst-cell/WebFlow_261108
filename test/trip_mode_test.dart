import 'dart:io';

import 'package:flow/models/design_theme.dart';
import 'package:flow/models/display_mode.dart';
import 'package:flow/services/trip_background_settings.dart';
import 'package:flow/widgets/modes/trip_mode_view.dart';
import 'package:flow/widgets/modes/trip_window.dart';
import 'package:flow/widgets/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Trip 모드 (2026-12-07 사용자 지시): Slim 배치에서 카운터 숫자·원 자리에 비행기 창문,
/// 설정 '여행배경'으로 고른 영상이 창문 안에서 재생된다.
void main() {
  test('모드 순환 마지막에 Trip이 있다', () {
    expect(DisplayMode.values.last, DisplayMode.trip);
  });

  testWidgets('창문이 보이고 카운터 숫자·원 버튼은 없으며 창문을 누르면 카운트', (tester) async {
    var count = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TripModeView(
          videoPath: '',
          onIncrement: () => count++,
          onReset: () {},
          theme: AppThemeData.getTheme(AppThemeMode.values.first),
          isAlarmOn: true,
          onToggleSound: () {},
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('tripWindow')), findsOneWidget);
    expect(find.byIcon(Icons.touch_app), findsNothing);
    expect(find.text('CLICK TO COUNT'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    await tester.tap(find.byType(TripWindow));
    expect(count, 1);
  });

  test('창문 비율은 사진과 같고 영상 확장자만 재생한다', () {
    expect(TripWindow.aspectRatio, closeTo(517 / 625, 1e-9));
    expect(TripWindow.isVideo('a/b.MP4'), isTrue);
    expect(TripWindow.isVideo('a/b.png'), isFalse);
  });

  test('여행배경 경로는 저장되고 다시 불러온다, 없으면 빈 값', () async {
    final dir = await Directory.systemTemp.createTemp('trip_bg');
    TripBackgroundSettings.overrideDirectory = dir;
    expect(await TripBackgroundSettings.load(), '');
    await TripBackgroundSettings.save('C:/x/sky.mp4');
    expect(await TripBackgroundSettings.load(), 'C:/x/sky.mp4');
    TripBackgroundSettings.overrideDirectory = null;
    await dir.delete(recursive: true);
  });

  testWidgets('설정에 여행배경 버튼과 반영 버튼이 있고 반영하면 경로를 넘긴다', (tester) async {
    String? applied;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsDialog(
          initialMaxSeconds: 3600,
          initialGlowMessage: '',
          initialIsAlarmOn: true,
          initialBgVideoPath: '',
          initialPlaybackSpeed: 1.0,
          initialBgOpacity: 1.0,
          initialUiOpacity: 1.0,
          initialTargetKey: null,
          initialTripVideoPath: 'C:/x/sky.mp4',
          onApply: ({newSeconds, newMessage, newAlarm, newPath, newSpeed,
              newBgOpacity, newUiOpacity, newKey, newFocusMode, newTripPath}) {
            if (newTripPath != null) applied = newTripPath;
          },
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('tripBgButton')), findsOneWidget);
    expect(find.text('✈ sky.mp4'), findsOneWidget);
    final reflect = find.text('여행배경 반영');
    await tester.ensureVisible(reflect);
    await tester.tap(reflect);
    expect(applied, 'C:/x/sky.mp4');
  });
}
