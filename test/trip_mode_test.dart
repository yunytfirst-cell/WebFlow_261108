import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:io';

import 'package:flow/models/display_mode.dart';
import 'package:flow/services/trip_background_settings.dart';
import 'package:flow/widgets/modes/trip_mode_view.dart';
import 'package:flow/widgets/modes/trip_window.dart';
import 'package:flow/widgets/clay_button.dart';
import 'package:flow/widgets/scaled_area.dart';
import 'package:flow/widgets/set_group.dart';
import 'package:flow/widgets/settings_dialog.dart';
import 'package:flow/widgets/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Trip 모드 (2026-12-07 사용자 지시): Slim 배치에서 카운터 숫자·원 자리에 비행기 창문,
/// 설정 '여행배경'으로 고른 영상이 창문 안에서 재생된다.
void main() {
  test('Trip이 1번 모드다 (앱 시작 모드, 순서 trip → normal → infoBar → timeline → slim)', () {
    expect(DisplayMode.values, [
      DisplayMode.trip,
      DisplayMode.normal,
      DisplayMode.infoBar,
      DisplayMode.timeline,
      DisplayMode.slim,
    ]);
  });

  testWidgets('창문만 보이고(문구·사운드·리셋 없음) 누르면 카운트, 공간을 비율대로 채운다', (tester) async {
    var count = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 800,
          height: 500,
          child: TripModeView(videoPaths: const [], onIncrement: () => count++),
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('tripWindow')), findsOneWidget);
    expect(find.text('CLICK TO COUNT'), findsNothing);
    expect(find.byIcon(Icons.refresh), findsNothing);
    expect(find.byIcon(Icons.volume_up), findsNothing);
    final size = tester.getSize(find.byType(TripWindow));
    // 세로가 모자라므로 세로 95%를 채우고 폭은 비율대로
    expect(size.height, closeTo(500 * TripModeView.fillRatio, 0.5));
    expect(size.width / size.height, closeTo(TripWindow.aspectRatio, 1e-6));
    await tester.tap(find.byType(TripWindow));
    expect(count, 1);
  });

  testWidgets('ScaledArea: 2/3로 줄여 그리고 줄어든 자리에서도 버튼이 눌린다', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(MaterialApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 600,
          child: ScaledArea(
            scale: TopBar.displayScale,
            unscaledHeight: 150,
            child: Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => tapped++,
                child: const SizedBox(key: ValueKey('rightBtn'), width: 60, height: 60),
              ),
            ),
          ),
        ),
      ),
    ));
    expect(tester.getSize(find.byType(ScaledArea)), const Size(600, 100));
    final rect = tester.getRect(find.byKey(const ValueKey('rightBtn')));
    expect(rect.right, closeTo(600, 0.01));
    expect(rect.width, closeTo(40, 0.01));
    await tester.tapAt(rect.center);
    expect(tapped, 1);
  });

  testWidgets('버튼은 반투명 유리 효과(위가 밝은 그라데이션·흰 테두리·그림자)', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(
        child: ClayButton(icon: Icons.add, baseColor: Color(0xFF151A22), isCircle: true),
      ),
    ));
    final box = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
    final deco = box.decoration! as BoxDecoration;
    final g = deco.gradient! as LinearGradient;
    expect(g.colors.first.computeLuminance(), greaterThan(g.colors.last.computeLuminance()));
    expect(deco.border, isNotNull);
    expect(deco.boxShadow, isNotEmpty);
  });

  test('하단 버튼은 예전의 1/2', () {
    expect(SetGroup.sizeScale, 0.5);
  });

  test('창문 비율은 사진과 같고 영상 확장자만 재생한다', () {
    expect(TripWindow.aspectRatio, closeTo(768 / 916, 1e-9));
    // 유리 구멍: 가운데 높이에선 좌우 끝까지, 위·아래 곡선에선 안으로 들어간다
    expect(TripWindow.glassInsetAt(400), 0);
    expect(TripWindow.glassInsetAt(150), greaterThan(0));
    expect(TripWindow.glassInsetAt(700), greaterThan(0));
    final path = TripWindow.glassPath(TripWindow.imageWidth);
    expect(path.contains(const Offset(340, 400)), isTrue);
    expect(path.contains(const Offset(40, 400)), isFalse); // 액자 위
    expect(path.contains(const Offset(340, 60)), isFalse); // 블라인드 위
    expect(TripWindow.isVideo('a/b.MP4'), isTrue);
    expect(TripWindow.isVideo('a/b.png'), isFalse);
  });

  // v1.16.11 사진 그대로(②): 영상 자르는 모양이 액자 PNG 구멍을 빈틈없이 덮는다
  test('영상 자르는 모양은 액자 PNG 구멍(투명)을 모두 덮는다', () async {
    final bytes = File(TripWindow.frameAsset).readAsBytesSync();
    final codec = await ui.instantiateImageCodec(bytes);
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    expect(image.width, TripWindow.imageWidth);
    final path = TripWindow.glassPath(TripWindow.imageWidth);
    var holes = 0, uncovered = 0;
    // 유리 근처만 본다 (이미지 바깥 테두리는 둥근 그라데이션으로 일부러 투명)
    for (var y = 80; y <= TripWindow.glassBottom + 10; y += 3) {
      for (var x = TripWindow.glassLeft.toInt() - 10; x <= TripWindow.glassRight + 10; x += 3) {
        final alpha = data.getUint8((y * image.width + x) * 4 + 3);
        if (alpha < 20) {
          holes++;
          if (!path.contains(Offset(x + 0.5, y + 0.5))) uncovered++;
        }
      }
    }
    expect(holes, greaterThan(10000));
    expect(uncovered, 0);
  });

  // v1.16.13 사용자 지적 "위 모서리 뾰족한 선" 원인: 구멍이 사진의 회색 안쪽 벽까지 뚫렸다.
  // 위쪽(y 120~460, 구름 위 하늘)에서 구멍 가장자리 바로 안쪽 점은 원본(airframe.png)에서 하늘 색이어야 한다.
  test('액자 구멍 위쪽 가장자리 안쪽은 원본 사진의 하늘(안쪽 벽을 뚫지 않음)', () async {
    Future<(ByteData, int)> load(String path) async {
      final img = (await (await ui.instantiateImageCodec(File(path).readAsBytesSync())).getNextFrame()).image;
      return ((await img.toByteData(format: ui.ImageByteFormat.rawRgba))!, img.width);
    }
    final (frame, fw) = await load(TripWindow.frameAsset);
    final (src, sw) = await load('tools/trip_frame/airframe.png');
    int fa(int x, int y) => frame.getUint8((y * fw + x) * 4 + 3);
    List<int> rgb(int x, int y) => [for (var c = 0; c < 3; c++) src.getUint8((y * sw + x) * 4 + c)];
    final cx = fw ~/ 2, pad = TripWindow.padX.toInt();
    var bad = 0, checked = 0;
    for (var y = 120; y <= 460; y += 5) {
      final sky = rgb(cx - pad, y);
      var l = cx, r = cx;
      while (fa(l - 1, y) < 240) {
        l--;
      }
      while (fa(r + 1, y) < 240) {
        r++;
      }
      for (final x in [l + 3, r - 3]) {
        final p = rgb(x - pad, y);
        final d = [for (var c = 0; c < 3; c++) (p[c] - sky[c]) * (p[c] - sky[c])].reduce((a, b) => a + b);
        checked++;
        if (d > 70 * 70) bad++;
      }
    }
    expect(checked, greaterThan(60));
    expect(bad, lessThanOrEqualTo(2));
  });

  // v1.16.14 사용자 지적 "가장자리 얼룩": 그늘은 가장자리에서 안쪽으로 고르게만 옅어진다(구름 무늬 없음)
  test('유리 안 그늘은 가장자리에서 안쪽으로 고르게 옅어진다(얼룩 없음)', () async {
    final bytes = File(TripWindow.frameAsset).readAsBytesSync();
    final image = (await (await ui.instantiateImageCodec(bytes)).getNextFrame()).image;
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    int alphaAt(int x, int y) => data.getUint8((y * image.width + x) * 4 + 3);
    final cx = image.width ~/ 2;
    var bumps = 0;
    for (var y = 300; y <= 780; y += 8) {
      var l = cx, r = cx;
      while (alphaAt(l - 1, y) < 240) {
        l--;
      }
      while (alphaAt(r + 1, y) < 240) {
        r++;
      }
      // 가장자리에서 안쪽으로 60px: 그늘이 다시 진해지면(+4 넘게) 얼룩
      for (var i = 2; i < 60; i++) {
        if (alphaAt(l + i, y) > alphaAt(l + i - 1, y) + 4) bumps++;
        if (alphaAt(r - i, y) > alphaAt(r - i + 1, y) + 4) bumps++;
      }
    }
    expect(bumps, 0);
  });

  // v1.16.15 사용자 지시 "외곽 부위 검정색 그라데이션 더 많이"(선택: 벽 전체):
  // 액자 바깥 끝은 배경과 같은 검정(거의 투명)에서 시작해 안쪽으로 서서히 원래 색이 된다(위·아래·옆 모두)
  test('액자 바깥 벽은 바깥 끝에서 안쪽으로 검정 그라데이션', () async {
    final bytes = File(TripWindow.frameAsset).readAsBytesSync();
    final image = (await (await ui.instantiateImageCodec(bytes)).getNextFrame()).image;
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    int alphaAt(int x, int y) => data.getUint8((y * image.width + x) * 4 + 3);
    final w = image.width, h = image.height, cy = h ~/ 2, cx = w ~/ 2;
    var l = 0, r = w - 1, t = 0, b = h - 1;
    while (alphaAt(l, cy) == 0) {
      l++;
    }
    while (alphaAt(r, cy) == 0) {
      r--;
    }
    while (alphaAt(cx, t) == 0) {
      t++;
    }
    while (alphaAt(cx, b) == 0) {
      b--;
    }
    for (final edge in [alphaAt(l + 3, cy), alphaAt(r - 3, cy), alphaAt(cx, t + 3), alphaAt(cx, b - 3)]) {
      expect(edge, lessThan(30)); // 바깥 끝 = 거의 검정(투명)
    }
    expect(alphaAt(l + 30, cy), inExclusiveRange(30, 200)); // 가운데쯤 = 반쯤
    expect(alphaAt(l + 90, cy), 255); // 벽 안쪽 테두리 = 원래 색
  });

  test('여행배경(폴더·파일들)은 저장되고 다시 불러온다, 없으면 빈 값, 예전 한 파일도 읽는다 (v1.17.0)', () async {
    final dir = await Directory.systemTemp.createTemp('trip_bg');
    TripBackgroundSettings.overrideDirectory = dir;
    expect((await TripBackgroundSettings.load()).isEmpty, isTrue);
    const files = TripBackground(files: ['C:/x/b.mp4', 'C:/x/a.mp4']);
    await TripBackgroundSettings.save(files);
    expect(await TripBackgroundSettings.load(), files);
    const folder = TripBackground(folder: 'C:/x/trip');
    await TripBackgroundSettings.save(folder);
    expect(await TripBackgroundSettings.load(), folder);
    // 1.16.x 파일: {"videoPath": "..."} → 파일 1개
    File('${dir.path}/${TripBackgroundSettings.folderName}/${TripBackgroundSettings.fileName}')
        .writeAsStringSync('{"videoPath":"C:/x/sky.mp4"}');
    expect(await TripBackgroundSettings.load(), const TripBackground(files: ['C:/x/sky.mp4']));
    TripBackgroundSettings.overrideDirectory = null;
    await dir.delete(recursive: true);
  });

  test('폴더면 폴더 안 영상 전부를 이름순(하위 폴더·영상 아닌 파일 제외), 파일이면 고른 순서 그대로 (v1.17.0)', () async {
    final dir = await Directory.systemTemp.createTemp('trip_list');
    for (final n in ['c.mp4', 'A.MOV', 'b.mkv', 'note.txt']) {
      File('${dir.path}/$n').writeAsStringSync('x');
    }
    Directory('${dir.path}/sub').createSync();
    File('${dir.path}/sub/d.mp4').writeAsStringSync('x');
    final names = TripBackground(folder: dir.path)
        .playlist()
        .map((x) => x.split(Platform.pathSeparator).last.split('/').last)
        .toList();
    expect(names, ['A.MOV', 'b.mkv', 'c.mp4']);
    expect(const TripBackground(files: ['z.mp4', 'a.mp4', 'n.txt']).playlist(), ['z.mp4', 'a.mp4']);
    expect(TripBackground(folder: '${dir.path}/none').playlist(), isEmpty);
    await dir.delete(recursive: true);
  });

  testWidgets('설정에 여행배경 파일·폴더 버튼과 반영 버튼이 있고 반영하면 목록을 넘긴다', (tester) async {
    TripBackground? applied;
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
          initialTrip: const TripBackground(files: ['C:/x/sky.mp4', 'C:/x/sea.mp4']),
          onApply: ({newSeconds, newMessage, newAlarm, newPath, newSpeed,
              newBgOpacity, newUiOpacity, newKey, newFocusMode, newTrip}) {
            if (newTrip != null) applied = newTrip;
          },
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('tripBgButton')), findsOneWidget);
    expect(find.byKey(const ValueKey('tripFolderButton')), findsOneWidget);
    expect(find.text('✈ sky.mp4 외 1개'), findsOneWidget);
    final reflect = find.byKey(const ValueKey('tripApplyButton'));
    await tester.ensureVisible(reflect);
    await tester.tap(reflect);
    expect(applied, const TripBackground(files: ['C:/x/sky.mp4', 'C:/x/sea.mp4']));
  });

  testWidgets('Trip 영상은 타이머를 따른다: playing·restartToken을 창문에 넘김 (v1.14.10)', (tester) async {
    Future<void> pump(bool playing, int restart) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: TripModeView(
              videoPaths: const [],
              onIncrement: () {},
              playing: playing,
              restartToken: restart,
            ),
          ),
        ));
    await pump(false, 0);
    var w = tester.widget<TripWindow>(find.byType(TripWindow));
    expect(w.playing, isFalse);
    expect(w.restartToken, 0);
    await pump(true, 1); // 영상 없이도 재생·리셋 전환에서 에러가 나지 않아야 한다
    w = tester.widget<TripWindow>(find.byType(TripWindow));
    expect(w.playing, isTrue);
    expect(w.restartToken, 1);
  });

  testWidgets('없는 영상들만 있으면 하나씩 건너뛰다 멈추고 노을 하늘을 그린다 (v1.17.0)', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: TripWindow(videoPaths: ['Z:/none/a.mp4', 'Z:/none/b.mp4', 'Z:/none/c.txt'], width: 300),
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(find.byType(DecoratedBox), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
