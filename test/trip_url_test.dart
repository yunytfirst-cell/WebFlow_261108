import 'dart:math' as math;
import 'dart:io';

import 'package:flow/engine/trip_background_settings.dart';
import 'package:flow/client/trip_url/glass_dock.dart';
import 'package:flow/engine/trip_url_scripts.dart';
import 'package:flow/client/trip_url/trip_url_window.dart';
import 'package:flow/client/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Trip URL 모드 (v1.18.0, 2026-12-09 사용자 지시 "설정에 영상 URL·파일 모드 2개, 선택해서 사용,
/// URL 링크 추가 창에 위에서 밑으로 적으면 순서대로 연속 재생, 코드는 완전 독립").
/// WebView2 화면(TripUrlWindow)은 테스트에서 띄울 수 없어 설정·저장·스크립트·버튼 묶음만 본다.
void main() {
  test('URL 링크 추가 글: 한 줄에 하나, 빈 줄·# 줄 건너뜀, 위→아래 순서', () {
    expect(
      TripUrlScripts.parseLines(' https://a.com/1 \r\n\n# 메모\nhttps://youtu.be/abcdefghijk\n'),
      ['https://a.com/1', 'https://youtu.be/abcdefghijk'],
    );
  });

  test('유튜브 주소는 시청 페이지로, 영상 파일 주소는 video 한 장 HTML로', () {
    final y = TripUrlScripts.resolve('https://youtu.be/abcdefghijk');
    expect(y, isA<WebPage>());
    expect((y as WebPage).url, 'https://www.youtube.com/watch?v=abcdefghijk');
    expect(TripUrlScripts.resolve('https://x.com/a.mp4'), isA<DirectVideo>());
  });

  test('연속 재생 스크립트: 반복·멈춤·끝 표시·광고 자동 건너뛰기', () {
    expect(TripUrlScripts.loopScript(true), contains('__tripLoop=true'));
    expect(TripUrlScripts.pauseScript(true), contains('v.pause()'));
    expect(TripUrlScripts.coverScript, contains('window.__tripLoop'));
    expect(TripUrlScripts.coverScript, contains('window.__tripEnded = true'));
    expect(TripUrlScripts.coverScript, contains('window.__tripPaused'));
    expect(TripUrlScripts.stateScript, contains("'END'"));
    expect(TripUrlScripts.autoSkipScript, contains('v.currentTime = v.duration'));
    expect(TripUrlScripts.autoSkipScript, isNot(contains(r'$')));
  });

  test('저장·불러오기: 모드·URL 목록, 예전 파일(모드 없음)은 파일 모드', () async {
    final dir = await Directory.systemTemp.createTemp('trip_url_');
    TripBackgroundSettings.overrideDirectory = dir;
    const v = TripBackground(
      files: ['C:/a.mp4'],
      mode: TripSource.url,
      urls: ['https://youtu.be/abcdefghijk', 'https://x.com/b.mp4'],
    );
    await TripBackgroundSettings.save(v);
    expect(await TripBackgroundSettings.load(), v);
    expect(v.useUrl, isTrue);
    expect(v.label, 'https://youtu.be/abcdefghijk 외 1개');
    expect(v.copyWith(mode: TripSource.file).useUrl, isFalse);
    File('${dir.path}/FlowSettings/trip_background.json')
        .writeAsStringSync('{"folder":"","files":["C:/old.mp4"]}');
    final old = await TripBackgroundSettings.load();
    expect(old.mode, TripSource.file);
    expect(old.files, ['C:/old.mp4']);
    expect(old.urls, isEmpty);
    TripBackgroundSettings.overrideDirectory = null;
    await dir.delete(recursive: true);
  });

  testWidgets('설정: 파일 모드 ↔ URL 모드, URL 버튼 → 링크 추가 창 → 반영하면 URL 목록', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    TripBackground? applied;
    var restarts = 0;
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
          initialTrip: const TripBackground(files: ['C:/x/sky.mp4']),
          onApply: ({newSeconds, newMessage, newAlarm, newPath, newSpeed,
              newBgOpacity, newUiOpacity, newKey, newFocusMode, newTrip}) {
            if (newTrip != null) applied = newTrip;
          },
          onRestartTrip: () => restarts++,
        ),
      ),
    ));
    // v1.21.0: 여행배경 반영 버튼 글자 = '배경'
    expect(SettingsDialog.tripApplyLabel, '배경');
    expect(find.text(SettingsDialog.tripApplyLabel), findsOneWidget);
    expect(find.text('여행배경 반영'), findsNothing);
    // 파일 모드에서 '배경'은 URL을 다시 시작하지 않는다
    await tester.ensureVisible(find.byKey(const ValueKey('tripApplyButton')));
    await tester.tap(find.byKey(const ValueKey('tripApplyButton')));
    expect(restarts, 0);
    applied = null;
    // 파일 모드: 파일·폴더 버튼
    expect(find.byKey(const ValueKey('tripBgButton')), findsOneWidget);
    expect(find.byKey(const ValueKey('tripUrlButton')), findsNothing);
    // URL 모드로
    await tester.ensureVisible(find.byKey(const ValueKey('tripModeUrl')));
    await tester.tap(find.byKey(const ValueKey('tripModeUrl')));
    await tester.pump();
    expect(find.byKey(const ValueKey('tripBgButton')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tripUrlButton')));
    await tester.pumpAndSettle();
    expect(find.text('URL 링크 추가'), findsOneWidget);
    expect(find.byKey(const ValueKey('tripUrlLogin')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('tripUrlText')),
      'https://youtu.be/abcdefghijk\n\nhttps://x.com/b.mp4',
    );
    await tester.pump();
    expect(find.text('주소 2개'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tripUrlOk')));
    await tester.pumpAndSettle();
    expect(find.text('✈ https://youtu.be/abcdefghijk 외 1개'), findsOneWidget);
    // v1.21.0: 확인만 눌러도 바로 앱에 적용(= 저장) — '배경'을 누르지 않고 설정을 닫아도 남는다
    expect(applied?.mode, TripSource.url);
    expect(applied?.urls, ['https://youtu.be/abcdefghijk', 'https://x.com/b.mp4']);
    expect(restarts, 0);
    applied = null;
    await tester.tap(find.byKey(const ValueKey('tripApplyButton')));
    expect(restarts, 1, reason: 'URL 모드의 배경 = 첫 URL부터 다시');
    expect(applied?.mode, TripSource.url);
    expect(applied?.urls, ['https://youtu.be/abcdefghijk', 'https://x.com/b.mp4']);
    expect(applied?.files, ['C:/x/sky.mp4'], reason: '파일 목록은 그대로 기억');
    // 파일 모드로 돌아가면 파일 이름이 다시 보인다
    await tester.tap(find.byKey(const ValueKey('tripModeFile')));
    await tester.pump();
    expect(find.text('✈ sky.mp4'), findsOneWidget);
  });

  testWidgets('유리 버튼 묶음: 접히면 AD만, 펼치면 원호를 따라 위→아래 AD · 칸들, 캡슐 밖은 누름 통과', (t) async {
    var open = false;
    await t.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (c, set) => Center(
          child: GlassDock(
            size: 24,
            area: _dockArea,
            arc: _dockArc,
            expanded: open,
            anchor: GlassDockItem(
              key: const ValueKey('ad'),
              tooltip: 'ad',
              icon: const Text('AD'),
              onTap: () => set(() => open = !open),
            ),
            items: const [
              GlassDockItem(key: ValueKey('in'), tooltip: 'in', icon: Icon(Icons.add)),
              GlassDockItem(key: ValueKey('out'), tooltip: 'out', icon: Icon(Icons.remove)),
            ],
          ),
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('in')), findsNothing);
    await t.tap(find.byKey(const ValueKey('ad')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('in')), findsOneWidget);
    // 펼침 자리(반지름 160, 36°)로 옮겨 원호를 따라 위→아래: AD → in → out (y가 커지고 x는 작아짐)
    final ad = t.getCenter(find.byKey(const ValueKey('ad')));
    final inC = t.getCenter(find.byKey(const ValueKey('in')));
    final outC = t.getCenter(find.byKey(const ValueKey('out')));
    expect(ad.dy < inC.dy && inC.dy < outC.dy, isTrue);
    expect(ad.dx > inC.dx && inC.dx > outC.dx, isTrue);
    final origin = t.getTopLeft(find.byType(GlassDock));
    expect((inC - origin - _dockArc.center).distance, closeTo(160, 0.5));
    // 캡슐 밖(영역 왼쪽 위)은 누름을 받지 않는다 — 뒤의 액자가 받음
    final hit = HitTestResult();
    t.binding.hitTestInView(hit, origin + const Offset(5, 5), t.view.viewId);
    expect(hit.path.any((e) => e.target is RenderMouseRegion), isFalse);
    await t.tap(find.byKey(const ValueKey('ad')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('in')), findsNothing);
  });

  testWidgets('유리 묶음 밝기: 평소 70% 어둡게, 광고 중(AD 밝음)은 늘 밝게 (v1.18.1)', (t) async {
    Future<double> opacity(bool adBright) async {
      await t.pumpWidget(MaterialApp(
        home: Center(
          child: GlassDock(
            size: 24,
            area: _dockArea,
            arc: _dockArc,
            expanded: false,
            anchor: GlassDockItem(key: const ValueKey('ad'), tooltip: 'ad', icon: const Text('AD'), bright: adBright),
            items: const [GlassDockItem(key: ValueKey('in'), tooltip: 'in', icon: Icon(Icons.add))],
          ),
        ),
      ));
      await t.pumpAndSettle();
      return t.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
    }
    expect(await opacity(false), GlassDock.dimOpacity);
    expect(find.byType(Tooltip), findsNothing, reason: 'v1.18.2 설명 텍스트(툴팁) 없음');
    expect(await opacity(true), 1.0);
  });

  testWidgets('집중모드 중(showDock false)에는 AD 유리 버튼이 없다 (v1.18.4)', (t) async {
    for (final show in [true, false]) {
      await t.pumpWidget(MaterialApp(
        home: Center(
          child: TripUrlWindow(urls: const ['https://example.com/a.mp4'], width: 300, showDock: show),
        ),
      ));
      await t.pump();
      expect(find.byType(GlassDock), show ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('tripUrlAd')), show ? findsOneWidget : findsNothing);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('펼친 AD가 액자 밖에 있어도 눌리고, 액자를 누르면 카운트 (v1.18.4, 위층 없이 창 안 Stack)', (t) async {
    var taps = 0;
    await t.pumpWidget(MaterialApp(
      home: Center(
        child: TripUrlWindow(urls: const ['https://example.com/a.mp4'], width: 300, onTap: () => taps++),
      ),
    ));
    await t.pump();
    final win = t.getRect(find.byType(TripUrlWindow).first);
    await t.tapAt(win.topLeft + const Offset(40, 40)); // 액자 왼쪽 위
    expect(taps, 1);
    final ad = find.byKey(const ValueKey('tripUrlAd'));
    await t.tap(ad);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tripUrlSound')), findsOneWidget);
    final adAt = t.getCenter(ad);
    expect(adAt.dx > win.right || adAt.dy > win.bottom, isTrue, reason: '펼친 AD는 액자 밖');
    await t.tapAt(adAt); // 액자 밖 → 접힘
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tripUrlSound')), findsNothing);
    expect(taps, 1, reason: '버튼 누름은 카운트가 아님');
    await t.pumpWidget(const SizedBox());
  });

  test('URL 목록 순서를 바꿔 저장·불러오면 바뀐 순서 그대로 (첫 줄 = 처음 재생)', () async {
    final dir = await Directory.systemTemp.createTemp('trip_url_order_');
    TripBackgroundSettings.overrideDirectory = dir;
    const v = TripBackground(mode: TripSource.url, urls: ['https://b.com/2.mp4', 'https://a.com/1.mp4']);
    await TripBackgroundSettings.save(v);
    expect((await TripBackgroundSettings.load()).urls.first, 'https://b.com/2.mp4');
    TripBackgroundSettings.overrideDirectory = null;
    await dir.delete(recursive: true);
  });

  testWidgets('URL 재생 순번: 처음·목록 순서 바뀜·배경(restartToken) 모두 첫 줄(0)부터', (tester) async {
    Future<int> pump(List<String> urls, int token) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TripUrlWindow(urls: urls, width: 300, restartToken: token),
        ),
      ));
      return (tester.state(find.byType(TripUrlWindow)) as dynamic).index as int;
    }
    expect(TripUrlWindow.firstIndex, 0);
    expect(await pump(const ['https://a.com/1.mp4', 'https://b.com/2.mp4'], 0), 0);
    expect(await pump(const ['https://b.com/2.mp4', 'https://a.com/1.mp4'], 0), 0);
    expect(await pump(const ['https://b.com/2.mp4', 'https://a.com/1.mp4'], 1), 0);
  });
}

const _dockArea = Size(300, 300);
const _dockArc = DockArc(
  center: Offset(80, 80),
  closedRadius: 120,
  closedAngle: 40 * math.pi / 180,
  openRadius: 160,
  openAngle: 36 * math.pi / 180,
);
