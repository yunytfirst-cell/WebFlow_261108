import 'dart:io';

import 'package:flow/services/focus_mode_settings.dart';
import 'package:flow/services/focus_text_settings.dart';
import 'package:flow/widgets/focus_mode/focus_mode_screen.dart';
import 'package:flow/widgets/focus_mode/focus_mode_steps.dart';
import 'package:flow/widgets/focus_mode/focus_sea_theme.dart';
import 'package:flow/widgets/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 집중모드 (2026-12-06 사용자 지시): 설정 켜기/끄기, 전체화면 안내 13장, 엔터·클릭으로 넘김.
void main() {
  Widget screen(VoidCallback onFinish) =>
      MaterialApp(home: FocusModeScreen(onFinish: onFinish));

  test('안내 글은 13장(X·3·2·1·Y·4·3·2·1·Z·2·1·0)이고 X·Y·Z·번호로 시작하지 않는다', () {
    expect(focusModeSteps.length, 13);
    expect(focusModeSteps.first, contains('몸을 준비합니다'));
    expect(focusModeSteps[4], contains('두뇌로 진입합니다'));
    expect(focusModeSteps[9], contains('최면 상태로 진입합니다'));
    expect(focusModeSteps.last, '필요한 창을 여세요');
    for (final s in focusModeSteps) {
      expect(s.trim(), isNot(matches(RegExp(r'^([XYZ]\s|\d+\.)'))));
    }
  });

  testWidgets('클릭·엔터로 다음 글, 마지막 글 다음에 끝난다', (tester) async {
    var finished = 0;
    await tester.pumpWidget(screen(() => finished++));
    expect(find.text(focusModeSteps[0]), findsOneWidget);

    await tester.tap(find.byType(FocusModeScreen));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(focusModeSteps[1]), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(focusModeSteps[2]), findsOneWidget);

    for (var i = 2; i < focusModeSteps.length - 1; i++) {
      await tester.tap(find.byType(FocusModeScreen));
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text(focusModeSteps.last), findsOneWidget);
    expect(finished, 0);
    await tester.tap(find.byType(FocusModeScreen));
    expect(finished, 1);
  });

  testWidgets('다른 입력칸에 초점이 있어도 엔터로 넘어간다 (마우스 클릭과 같음)', (tester) async {
    final field = FocusNode();
    addTearDown(field.dispose);
    Widget app(bool show) => MaterialApp(
          home: Scaffold(
            body: Stack(children: [
              TextField(focusNode: field),
              if (show) Positioned.fill(child: FocusModeScreen(onFinish: () {})),
            ]),
          ),
        );
    await tester.pumpWidget(app(false));
    field.requestFocus();
    await tester.pump();
    expect(field.hasFocus, isTrue);

    await tester.pumpWidget(app(true));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(focusModeSteps[1]), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(focusModeSteps[2]), findsOneWidget);
    expect(field.hasFocus, isFalse);
  });

  testWidgets('Esc를 누르면 중간에 끝난다', (tester) async {
    var finished = 0;
    await tester.pumpWidget(screen(() => finished++));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(finished, 1);
  });

  test('넘길 때마다 배경 테마 색이 바뀌고, 바탕은 모두 어둡다', () {
    for (var i = 0; i < focusModeSteps.length - 1; i++) {
      expect(FocusModeScreen.themeFor(i), isNot(FocusModeScreen.themeFor(i + 1)));
      expect(FocusModeScreen.colorFor(i), isNot(FocusModeScreen.colorFor(i + 1)));
    }
    for (final t in seaThemes) {
      expect(t.gradient.length, FocusModeScreen.seaGradientStops.length);
      expect(t.blobs.length, 3);
      for (final c in t.gradient) {
        expect(c.computeLuminance(), lessThan(0.05), reason: '$c');
      }
    }
    expect(FocusModeScreen.waveCycle, const Duration(seconds: 6));
  });

  testWidgets('오토레이아웃: 창 크기·글자 크기가 바뀌어도 넘치지 않는다', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const sizes = [Size(800, 600), Size(1280, 800), Size(2560, 1440)];
    for (final size in sizes) {
      for (final scale in [1.0, 1.6]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
              child: FocusModeScreen(
                onFinish: () {},
                // 가장 긴 글을 보여 준다
                steps: const [
                  "지금부터 '1시간' 동안 '오직 일'에만\n완벽히 몰입한다\n10번 말하기",
                  '심호흡\n4초 숨 마시기, 7초 참기, 8초 천천히 뱉기\n2회 하세요',
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: '$size × $scale');
      }
    }
  });

  test('설정은 파일에 저장되고 다시 읽힌다 (없으면 꺼짐)', () async {
    final dir = await Directory.systemTemp.createTemp('flow_focus_');
    addTearDown(() => dir.delete(recursive: true));
    FocusModeSettings.overrideDirectory = dir;
    addTearDown(() => FocusModeSettings.overrideDirectory = null);
    expect(await FocusModeSettings.load(), isFalse);
    await FocusModeSettings.save(true);
    expect(await FocusModeSettings.load(), isTrue);
    await FocusModeSettings.save(false);
    expect(await FocusModeSettings.load(), isFalse);
  });

  testWidgets('설정 창의 집중모드 스위치를 켜면 onApply(newFocusMode: true)', (tester) async {
    bool? applied;
    await tester.pumpWidget(
      MaterialApp(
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
            onApply: ({newSeconds, newMessage, newAlarm, newPath, newSpeed,
                newBgOpacity, newUiOpacity, newKey, newFocusMode, newTripPath}) {
              if (newFocusMode != null) applied = newFocusMode;
            },
          ),
        ),
      ),
    );
    final sw = find.byKey(const ValueKey('focusModeSwitch'));
    await tester.ensureVisible(sw);
    await tester.tap(sw);
    await tester.pump();
    expect(applied, isTrue);
  });

  test('초집중문장: 빈 줄로 장을 나누고 줄바꿈은 한 장 안에 남는다', () {
    const text = '첫 장\n둘째 줄\n\n둘째 장\r\n  \r\n셋째 장\n\n\n';
    expect(FocusTextSettings.parse(text), ['첫 장\n둘째 줄', '둘째 장', '셋째 장']);
    expect(FocusTextSettings.parse(FocusTextSettings.format(focusModeSteps)),
        focusModeSteps);
  });

  test('초집중문장 파일: 없으면 기본 글로 만들고, 저장한 글을 읽는다', () async {
    final dir = await Directory.systemTemp.createTemp('flow_focus_text_');
    addTearDown(() => dir.delete(recursive: true));
    FocusTextSettings.overrideDirectory = dir;
    addTearDown(() => FocusTextSettings.overrideDirectory = null);
    expect(await FocusTextSettings.loadSteps(), focusModeSteps);
    expect(await (await FocusTextSettings.file()).exists(), isTrue);
    await FocusTextSettings.saveText('하나\n\n둘');
    expect(await FocusTextSettings.loadSteps(), ['하나', '둘']);
    await FocusTextSettings.saveText('  \n');
    expect(await FocusTextSettings.loadSteps(), focusModeSteps);
  });
}
