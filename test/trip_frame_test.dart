import 'dart:io';
import 'dart:ui' as ui;
import 'package:flow/services/trip_background_settings.dart';
import 'package:flow/trip_url/trip_url_scripts.dart';
import 'package:flow/widgets/modes/trip_frame.dart';
import 'package:flow/widgets/modes/trip_mode_view.dart';
import 'package:flow/widgets/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 액자 종류·볼록 렌즈·영상 위치 이동 (v1.19.0)
void main() {
  test('액자마다: 그림 크기가 맞고, 자르는 모양이 유리 구멍을 덮고 밖으로 새지 않는다', () async {
    for (final f in TripFrame.values.skip(1)) {
      final codec = await ui.instantiateImageCodec(File(f.asset).readAsBytesSync());
      final im = (await codec.getNextFrame()).image;
      expect(Size(im.width * 1.0, im.height * 1.0), f.size, reason: f.name);
      final px = (await im.toByteData())!;
      final path = f.glassPath(f.size.width);
      var uncovered = 0, leak = 0;
      for (var y = 0; y < im.height; y += 3) {
        for (var x = 1; x < im.width; x += 3) {
          final a = px.getUint8((y * im.width + x) * 4 + 3);
          final inside = path.contains(Offset(x + .5, y + .5));
          // 유리 안 그늘은 알파 128 아래. 바깥 흐림은 유리 자리 밖이라 제외 (둥근 창은 감싼 사각형 모서리도 바깥)
          final at = Offset(x * 1.0, y * 1.0), g = f.glass;
          final n = at - g.center;
          final corner = f == TripFrame.submarine &&
              (Offset(n.dx / g.width, n.dy / g.height) * 2).distance > 1.1;
          if (a < 120 && !inside && g.contains(at) && !corner) uncovered++;
          if (inside && a < 250 && a > 160) leak++;
        }
      }
      expect(uncovered, lessThan(30), reason: '${f.name} 유리인데 영상이 안 보임');
      expect(leak, lessThan(im.width), reason: '${f.name} 반투명 테두리로 영상이 샘');
    }
  });

  test('영상 위치: 어디로 옮겨도 빈틈 없이 덮고, 끌면 ±1에서 멈춘다', () {
    for (final box in const [Size(400, 480), Size(1000, 440)]) {
      for (final a in const [16 / 9, 9 / 16, 1.0]) {
        for (final p in const [Offset.zero, Offset(1, 0), Offset(0, -1), Offset(-1, 1), Offset(.3, .6)]) {
          final r = TripPan.place(p, box, a).inflate(.01);
          expect(r.left <= 0 && r.top <= 0 && r.right >= box.width && r.bottom >= box.height, isTrue,
              reason: '$box $a $p → $r');
          expect(r.width / r.height, closeTo(a, .01));
        }
      }
    }
    expect(TripPan.drag(Offset.zero, const Offset(9999, -9999), const Size(400, 480), 1), const Offset(1, -1));
  });

  test('URL 모드도 같은 최소 이동 폭과 위치 변수를 쓴다', () {
    expect(TripUrlScripts.coverScript, contains('travel = ${TripPan.minTravel};'));
    expect(TripUrlScripts.coverScript, isNot(contains('MIN_TRAVEL')));
    expect(TripUrlScripts.panScript(const Offset(.5, -1)), allOf(contains("'0.500'"), contains("'-1.000'")));
  });

  test('저장·불러오기, 예전 파일은 비행기 창문·렌즈 끔·가운데', () async {
    final dir = await Directory.systemTemp.createTemp('trip_frame_');
    TripBackgroundSettings.overrideDirectory = dir;
    addTearDown(() {
      TripBackgroundSettings.overrideDirectory = null;
      dir.deleteSync(recursive: true);
    });
    const v = TripBackground(frame: TripFrame.submarine, lens: true, pan: Offset(.25, -.5));
    await TripBackgroundSettings.save(v);
    expect(await TripBackgroundSettings.load(), v);
    File('${dir.path}/FlowSettings/trip_background.json').writeAsStringSync('{"files":["C:/a.mp4"]}');
    expect(await TripBackgroundSettings.load(), const TripBackground(files: ['C:/a.mp4']));
  });

  testWidgets('끌면 영상 위치가 바뀌고 카운트는 안 오른다, 누르면 카운트', (t) async {
    Offset? saved;
    var count = 0;
    await t.pumpWidget(MaterialApp(
      home: TripModeView(
        videoPaths: const [],
        frame: TripFrame.train,
        lens: true,
        onIncrement: () => count++,
        onPanChanged: (p) => saved = p,
      ),
    ));
    await t.drag(find.byKey(const ValueKey('tripWindow')), const Offset(60, 40));
    await t.pump();
    expect(saved!.dx, greaterThan(0));
    expect(saved!.dy, greaterThan(0));
    expect(count, 0);
    await t.tap(find.byKey(const ValueKey('tripWindow')));
    expect(count, 1);
  });

  testWidgets('URL 모드도 액자를 끌면 위치가 바뀐다', (t) async {
    Offset? saved;
    await t.pumpWidget(MaterialApp(
      home: TripModeView(
        videoPaths: const [],
        urls: const ['https://example.com/a.mp4'],
        frame: TripFrame.submarine,
        onIncrement: () {},
        onPanChanged: (p) => saved = p,
      ),
    ));
    await t.dragFrom(t.getCenter(find.byType(TripModeView)), const Offset(-80, 50));
    await t.pump();
    expect(saved!.dx, lessThan(0));
    expect(saved!.dy, greaterThan(0));
  });

  testWidgets('설정: 액자·렌즈는 누르면 바로 적용, 반영 안 한 영상 목록은 섞이지 않는다', (t) async {
    t.view.physicalSize = const Size(1200, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    TripBackground? applied;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsDialog(
          initialMaxSeconds: 60,
          initialGlowMessage: '',
          initialIsAlarmOn: true,
          initialBgVideoPath: '',
          initialPlaybackSpeed: 1,
          initialBgOpacity: 1,
          initialUiOpacity: 1,
          initialTargetKey: null,
          initialTrip: const TripBackground(files: ['C:/a.mp4'], pan: Offset(.5, 0)),
          onApply: ({newSeconds, newMessage, newAlarm, newPath, newSpeed, newBgOpacity,
              newUiOpacity, newKey, newFocusMode, newTrip}) {
            if (newTrip != null) applied = newTrip;
          },
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('tripModeUrl')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('tripFrame_cockpit')));
    await t.pump();
    expect(applied!.frame, TripFrame.cockpit);
    expect(applied!.mode, TripSource.file);
    await t.tap(find.byKey(const ValueKey('tripLensSwitch')));
    await t.pump();
    expect(applied!.lens, isTrue);
    await t.tap(find.byKey(const ValueKey('tripPanReset')));
    await t.pump();
    expect(applied!.pan, Offset.zero);
    expect(applied!.files, ['C:/a.mp4']);
  });
}
