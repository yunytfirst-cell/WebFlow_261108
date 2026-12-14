import 'dart:io';
import 'package:flow/services/list_position_service.dart';
import 'package:flow/widgets/awareness_list_sidebar.dart';
import 'package:flow/widgets/goal_list_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 마지막 선택 위치 기억(v1.19.0)과 Home/End — 두 리스트 공통
void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('list_pos_');
    ListPositionService.overrideDirectory = dir;
  });
  tearDown(() {
    ListPositionService.overrideDirectory = null;
    dir.deleteSync(recursive: true);
  });

  List<String> texts(int n) => [for (var i = 0; i < n; i++) '항목 $i${'\n줄' * (i % 4)}'];

  Widget app(bool goal, String path, List<String> items) => MaterialApp(
        home: Scaffold(
          body: goal
              ? GoalListSidebar(
                  key: UniqueKey(),
                  runRecords: const {}, onRunRecordsChanged: () {}, onLoadDirectoryChanged: (_) {},
                  onSelectGoal: (_) {}, onDeleteGoal: (_) {}, onClose: () {}, initialTitle: 'T',
                  initialGoals: [for (final x in items) GoalItem(text: x)],
                  onTitleChanged: (_) {}, onGoalsChanged: (_) {},
                  initialFilePath: path, onFilePathChanged: (_) {},
                )
              : AwarenessListSidebar(
                  key: UniqueKey(),
                  onSelectItem: (_) {}, onDeleteItem: (_) {}, runRecords: const {},
                  onRunRecordsChanged: () {}, onLoadDirectoryChanged: (_) {}, onClose: () {},
                  initialTitle: 'T', initialItems: [for (final x in items) AwarenessItem(text: x)],
                  initialFilePath: path, onTitleChanged: (_) {}, onItemsChanged: (_) {},
                  onFilePathChanged: (_) {},
                ),
        ),
      );

  testWidgets('다시 열면 마지막 선택 항목이 화면에 보이고 순서는 그대로', (t) async {
    for (final goal in [true, false]) {
      for (final index in [45, 3, 59]) {
        final items = texts(60), path = '${dir.path}/a$goal.txt';
        await ListPositionService.save(path, index, items[index]);
        await t.pumpWidget(app(goal, path, items));
        await t.pumpAndSettle();
        final field = find.widgetWithText(TextField, items[index]);
        expect(field.hitTestable(), findsOneWidget, reason: 'goal=$goal $index');
        expect(find.text('${index + 1}'), findsOneWidget, reason: '순번 그대로');
      }
    }
  });

  testWidgets('항목을 누르면 위치가 기억된다, 번호가 어긋나면 같은 글을 찾는다', (t) async {
    final path = '${dir.path}/b.txt';
    await t.pumpWidget(app(true, path, ['가', '나', '다']));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextField, '나'));
    await t.pumpAndSettle();
    expect(await ListPositionService.load(path, ['가', '나', '다']), 1);
    expect(await ListPositionService.load(path, ['새', '가', '다', '나']), 3);
    expect(await ListPositionService.load(path, ['x']), 0);
    expect(await ListPositionService.load('${dir.path}/none.txt', ['x']), isNull);
  });

  testWidgets('Home = 항목 글 맨 앞, End = 맨 끝 (여러 줄, 두 리스트), Shift면 선택', (t) async {
    const text = '첫 줄\n둘째 줄\n셋째 줄';
    for (final goal in [true, false]) {
      await t.pumpWidget(app(goal, '${dir.path}/c.txt', [text, '다음']));
      await t.pumpAndSettle();
      final field = find.widgetWithText(TextField, text);
      await t.tap(field);
      await t.pump();
      final c = t.widget<TextField>(field).controller!;
      c.selection = const TextSelection.collapsed(offset: 6);
      await t.sendKeyEvent(LogicalKeyboardKey.home);
      await t.pump();
      expect(c.selection, const TextSelection.collapsed(offset: 0));
      await t.sendKeyEvent(LogicalKeyboardKey.end);
      await t.pump();
      expect(c.selection.baseOffset, text.length);
      expect(c.selection.isCollapsed, isTrue);
      await t.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await t.sendKeyEvent(LogicalKeyboardKey.home);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await t.pump();
      expect((c.selection.start, c.selection.end), (0, text.length));
    }
  });
}
