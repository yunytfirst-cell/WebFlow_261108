import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flow/client/memo/memo_board.dart';
import 'package:flow/client/memo_pad.dart';
import 'package:flow/client/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 파일 선택창 대신 [path]를 고르거나 저장 위치로 준다.
class _FakePicker extends FilePicker {
  late String path;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async => FilePickerResult([
    PlatformFile(path: path, name: path.split(RegExp(r'[/\\]')).last, size: 0),
  ]);

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async => path;
}

/// 화면 버튼 → 실제 파일까지의 저장 형식 (구역 나누기 전후로 같아야 한다, 2027-01-01).
/// 문서 폴더는 임시 폴더로 바꿔 사용자 파일을 건드리지 않는다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late _FakePicker picker;
  const paths = MethodChannel('plugins.flutter.io/path_provider');

  setUp(() {
    dir = Directory.systemTemp.createTempSync('flow_storage_');
    FilePicker.platform = picker = _FakePicker();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, (_) async => dir.path);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, null);
    dir.deleteSync(recursive: true);
  });

  Future<void> settleIo(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  Future<void> show(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
    await settleIo(tester);
  }

  testWidgets('메모 보드: 열기 → 다른 이름 저장이 같은 글', (tester) async {
    const text =
        'BOARD_TITLE|내 보드\n'
        'ID|WIDTH|HEIGHT|X|Y|TEXT\n'
        r'7|210.0|130.0|40.0|60.5|첫 줄\n둘째 줄'
        '\n';
    picker.path = '${dir.path}/보드.txt';
    final file = File(picker.path)..writeAsStringSync(text);
    await show(tester, const MemoBoard());
    await tester.tap(find.byTooltip('열기'));
    await settleIo(tester);
    expect(find.text('내 보드'), findsOneWidget);
    expect(find.text('첫 줄\n둘째 줄'), findsOneWidget);

    file.writeAsStringSync('지움');
    await tester.tap(find.byTooltip('저장'));
    await settleIo(tester);
    expect(file.readAsStringSync(), text);
    expect(find.text('내 보드 저장 완료!'), findsOneWidget);

    // 빈 파일은 아무것도 열지 않는다
    file.writeAsStringSync('');
    await tester.tap(find.byTooltip('열기'));
    await settleIo(tester);
    expect(find.text('내 보드'), findsOneWidget);

    // 파일이 없는 새 보드는 저장 위치를 고른 뒤 저장한다
    picker.path = '${dir.path}/새 보드.txt';
    await tester.tap(find.byTooltip('새 보드'));
    await tester.pump();
    await tester.tap(find.byTooltip('저장'));
    await settleIo(tester);
    expect(
      File(picker.path).readAsStringSync(),
      'BOARD_TITLE|보드 3\nID|WIDTH|HEIGHT|X|Y|TEXT\n',
    );
  });

  testWidgets('메모장: memo_data.txt를 읽고 같은 형식으로 저장', (tester) async {
    const good = r'1|100.0|120.0|250.0|180.0|가\n나';
    final file = File('${dir.path}/memo_data.txt')
      ..writeAsStringSync('$good\n짧은줄\n');
    await show(tester, const MemoPad());
    expect(find.text('가\n나'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.save));
    await settleIo(tester);
    expect(
      file.readAsStringSync(),
      '$good\n짧은줄|50.0|50.0|250.0|180.0|\n',
    );
    expect(find.text('데이터가 저장되었습니다.'), findsOneWidget);
  });

  testWidgets('설정 배경: 고른 파일을 bg_media에 복사', (tester) async {
    picker.path = '${dir.path}/원본.png';
    File(picker.path).writeAsStringSync('그림');
    await show(
      tester,
      SettingsDialog(
        initialMaxSeconds: 60,
        initialGlowMessage: '',
        initialIsAlarmOn: false,
        initialBgVideoPath: '',
        initialPlaybackSpeed: 1,
        initialBgOpacity: 1,
        initialUiOpacity: 1,
        initialTargetKey: null,
        onApply:
            ({
              newSeconds,
              newMessage,
              newAlarm,
              newPath,
              newSpeed,
              newBgOpacity,
              newUiOpacity,
              newKey,
              newFocusMode,
              newTrip,
            }) {},
      ),
    );
    await tester.ensureVisible(find.text('파일 찾기').first);
    await tester.tap(find.text('파일 찾기').first);
    await settleIo(tester);
    expect(File('${dir.path}/bg_media/원본.png').readAsStringSync(), '그림');
    expect(find.text('📂 원본.png'), findsOneWidget);
  });
}
