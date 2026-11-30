import 'dart:io';

import 'package:flow/services/item_text_style.dart';
import 'package:flow/services/list_file_service.dart';
import 'package:flow/services/list_period.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final kind in ListFileKind.values) {
    test('${kind.name} files round-trip title, items and run counter', () {
      final serialized = ListFileService.serialize(
        kind: kind,
        title: '일정',
        items: ['첫 줄\n둘째 줄', '다음 항목'],
        runRecords: {'2026-11-11': 3, '2026-11-10': 2},
      );

      final parsed = ListFileService.parse(serialized, kind: kind);

      expect(parsed.title, '일정');
      expect(parsed.items, ['첫 줄\n둘째 줄', '다음 항목']);
      expect(parsed.runRecords, {'2026-11-10': 2, '2026-11-11': 3});
    });
  }

  test('goal and awareness lists use separate folders and run lines', () {
    expect(ListFileKind.goal.directoryName, 'FlowSchedules');
    expect(ListFileKind.awareness.directoryName, 'FlowAwareness');

    final goal = ListFileService.serialize(
      kind: ListFileKind.goal,
      title: '목표',
      items: ['항목'],
      runRecords: {'2026-11-12': 4},
    );
    final awareness = ListFileService.serialize(
      kind: ListFileKind.awareness,
      title: '알아차림',
      items: ['항목'],
      runRecords: {'2026-11-12': 1},
    );

    expect(goal, contains('[RUN] 2026-11-12: 4'));
    expect(awareness, contains('[AWARE_RUN] 2026-11-12: 1'));
    expect(awareness, isNot(contains('[RUN] ')));
  });

  test('a list never picks up the other list\'s run counter', () {
    const content =
        '[AWARE]: 알아차림\n'
        '[RUN] 2026-11-12: 7\n'
        '[AWARE_RUN] 2026-11-12: 2\n'
        '[AWARE_ITEM:1]\n항목\n[END_AWARE_ITEM]\n';

    final awareness = ListFileService.parse(
      content,
      kind: ListFileKind.awareness,
    );
    final goal = ListFileService.parse(content, kind: ListFileKind.goal);

    expect(awareness.runRecords, {'2026-11-12': 2});
    expect(awareness.items, ['항목']);
    expect(goal.runRecords, {'2026-11-12': 7});
    expect(goal.items, ['항목']);
  });

  test('legacy numbered list files remain readable', () {
    final parsed = ListFileService.parse(
      '[PJT]: 기존 파일\n1. 첫 항목\n이어지는 내용\n2. 둘째 항목\n',
      kind: ListFileKind.goal,
    );

    expect(parsed.title, '기존 파일');
    expect(parsed.items, ['첫 항목\n이어지는 내용', '둘째 항목']);
    expect(parsed.runRecords, isEmpty);
  });

  test('picker start folder is normalized with a trailing separator', () {
    final sep = Platform.pathSeparator;
    expect(
      ListFileService.pickerInitialDirectory(r'C:/Docs\FlowAwareness'),
      'C:${sep}Docs${sep}FlowAwareness$sep',
    );
    expect(
      ListFileService.pickerInitialDirectory('C:${sep}Docs$sep'),
      'C:${sep}Docs$sep',
    );
  });

  group('saveTargetPath: 제목이 파일 이름과 다르면 새 파일, 기존 파일 유지', () {
    final sep = Platform.pathSeparator;
    final folder = 'C:${sep}Lists';
    final opened = '$folder$sep월요일.txt';

    test('열린 파일이 없으면 작업 폴더에 제목 파일명으로', () {
      expect(
        ListFileService.saveTargetPath(
          currentFilePath: null,
          directory: 'D:/Docs',
          fileName: '할일.txt',
          exists: (_) => false,
        ),
        'D:/Docs/할일.txt',
      );
    });

    test('제목이 열린 파일 이름과 같으면 그 파일에 덮어쓴다 (대소문자 무시)', () {
      expect(
        ListFileService.saveTargetPath(
          currentFilePath: opened,
          directory: 'D:/Docs',
          fileName: '월요일.txt',
          exists: (_) => true,
        ),
        opened,
      );
      final upper = '$folder${sep}Plan.TXT';
      expect(
        ListFileService.saveTargetPath(
          currentFilePath: upper,
          directory: 'D:/Docs',
          fileName: 'plan.txt',
          exists: (_) => true,
        ),
        upper,
      );
    });

    test('제목이 다르면 열린 파일과 같은 폴더에 제목 이름으로 새 파일', () {
      expect(
        ListFileService.saveTargetPath(
          currentFilePath: opened,
          directory: 'D:/Docs',
          fileName: '화요일.txt',
          exists: (p) => p == opened,
        ),
        '$folder$sep화요일.txt',
      );
    });

    test('새 이름 파일이 이미 있으면 덮어쓰지 않고 번호를 붙인다', () {
      final taken = {opened, '$folder$sep화요일.txt', '$folder$sep화요일 (2).txt'};
      expect(
        ListFileService.saveTargetPath(
          currentFilePath: opened,
          directory: 'D:/Docs',
          fileName: '화요일.txt',
          exists: taken.contains,
        ),
        '$folder$sep화요일 (3).txt',
      );
    });

    test('번호가 붙은 파일(화요일 (3).txt)을 열고 제목이 화요일이면 그 파일에 덮어쓴다', () {
      final numbered = '$folder$sep화요일 (3).txt';
      expect(
        ListFileService.saveTargetPath(
          currentFilePath: numbered,
          directory: 'D:/Docs',
          fileName: '화요일.txt',
          exists: (_) => true,
        ),
        numbered,
      );
    });

    test('제목에 정규식 특수문자가 있어도 같은 제목으로 인정', () {
      final special = '$folder${sep}a+b (1).txt';
      expect(
        ListFileService.saveTargetPath(
          currentFilePath: special,
          directory: 'D:/Docs',
          fileName: 'a+b (1).txt',
          exists: (_) => true,
        ),
        special,
      );
    });

    test('실제 파일: 제목을 바꿔 저장해도 기존 파일 내용이 그대로 남는다', () {
      final dir = Directory.systemTemp.createTempSync('flow_save_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final old = File('${dir.path}$sep월요일.txt')..writeAsStringSync('기존');
      final target = ListFileService.saveTargetPath(
        currentFilePath: old.path,
        directory: dir.path,
        fileName: '화요일.txt',
      );
      File(target).writeAsStringSync('새것');
      expect(old.readAsStringSync(), '기존');
      expect(File('${dir.path}$sep화요일.txt').readAsStringSync(), '새것');
    });
  });

  for (final kind in ListFileKind.values) {
    test('${kind.name} files keep folded (collapsed) state per item', () {
      final serialized = ListFileService.serialize(
        kind: kind,
        title: '접기',
        items: ['긴 항목\n둘째 줄', '펼친 항목', '[FOLDED]로 시작하는 글'],
        runRecords: {},
        collapsed: [true, false, false],
      );
      expect(serialized, contains('[${kind.itemMarker}:1]\n[FOLDED]\n긴 항목'));

      final parsed = ListFileService.parse(serialized, kind: kind);
      expect(parsed.items, ['긴 항목\n둘째 줄', '펼친 항목', '[FOLDED]로 시작하는 글']);
      expect(parsed.collapsed, [true, false, false]);
    });

    test('${kind.name} applyFoldState changes only fold marks on disk', () {
      final disk = ListFileService.serialize(
        kind: kind,
        title: '디스크 제목',
        items: ['가', '나', '가'],
        runRecords: {'2026-11-21': 2},
        collapsed: [false, true, false],
      );

      final updated = ListFileService.applyFoldState(
        disk,
        kind: kind,
        screenItems: [
          (text: '가', collapsed: true),
          (text: '나', collapsed: false),
          (text: '가', collapsed: false),
          (text: '저장 안 한 새 항목', collapsed: true),
        ],
      );
      final parsed = ListFileService.parse(updated, kind: kind);

      expect(parsed.title, '디스크 제목');
      expect(parsed.items, ['가', '나', '가']);
      expect(parsed.runRecords, {'2026-11-21': 2});
      expect(parsed.collapsed, [true, false, false]);
    });
  }

  test('old files without fold marks open fully expanded', () {
    final parsed = ListFileService.parse(
      '[PJT]: 예전\n[GOAL:1]\n항목\n[END_GOAL]\n1. 옛 형식\n',
      kind: ListFileKind.goal,
    );
    expect(parsed.items, ['항목', '옛 형식']);
    expect(parsed.collapsed, [false, false]);
  });

  // 2026-11-25: 서식은 선택한 글자 구간마다 [SPAN] 줄로 저장·복원된다
  for (final kind in ListFileKind.values) {
    test(
      '${kind.name} item style spans round-trip and survive fold updates',
      () {
        const styled = ItemTextStyle(
          color: 0xE6B422,
          sizeScale: 1.2,
          bold: true,
          italic: true,
          underline: true,
          strike: true,
        );
        const spans = [
          StyleSpan(2, 4, styled),
          StyleSpan(5, 6, ItemTextStyle(bold: true)),
        ];
        final serialized = ListFileService.serialize(
          kind: kind,
          title: '서식',
          items: ['꾸민 항목 글', '보통 항목'],
          runRecords: const {},
          collapsed: [true, false],
          spans: [spans, const []],
        );
        expect(
          serialized,
          contains(
            '[SPAN] 2-4 color=E6B422;size=1.2;bold;italic;underline;strike',
          ),
        );
        expect(serialized, contains('[SPAN] 5-6 bold'));
        expect('[SPAN]'.allMatches(serialized).length, 2);

        final parsed = ListFileService.parse(serialized, kind: kind);
        expect(parsed.items, ['꾸민 항목 글', '보통 항목']);
        expect(parsed.collapsed, [true, false]);
        expect(parsed.spans, [spans, const <StyleSpan>[]]);

        final refolded = ListFileService.applyFoldState(
          serialized,
          kind: kind,
          screenItems: [
            (text: '꾸민 항목 글', collapsed: false),
            (text: '보통 항목', collapsed: true),
          ],
        );
        final again = ListFileService.parse(refolded, kind: kind);
        expect(again.collapsed, [false, true]);
        expect(again.spans, [spans, const <StyleSpan>[]]);
      },
    );
  }

  test('old whole-item [STYLE] lines load as a span over the whole item', () {
    final parsed = ListFileService.parse(
      '[PJT]: 예전\n[GOAL:1]\n[STYLE] italic\n항목글\n[END_GOAL]\n',
      kind: ListFileKind.goal,
    );
    expect(parsed.items, ['항목글']);
    expect(parsed.spans.first, [
      const StyleSpan(0, 3, ItemTextStyle(italic: true)),
    ]);
  });
  // 2026-11-29: 기간 박스의 시작·끝 날짜는 [PERIOD] 줄로 저장, 없으면 줄을 안 쓰고 예전 파일도 읽힌다
  for (final kind in ListFileKind.values) {
    test('${kind.name} 기간 줄 저장·읽기·접기 저장 뒤에도 유지', () {
      for (final (start, end) in [
        (DateTime(2026, 11, 29), DateTime(2026, 12, 31)),
        (DateTime(2026, 11, 29), null),
        (null, DateTime(2026, 12, 31)),
      ]) {
        final text = ListFileService.serialize(
          kind: kind,
          title: '일정',
          items: ['항목'],
          runRecords: {'2026-11-29': 1},
          period: ListPeriod(start: start, end: end),
        );
        expect(text, contains(ListPeriod.linePrefix));
        for (final content in [
          text,
          ListFileService.applyFoldState(
            text,
            kind: kind,
            screenItems: [(text: '항목', collapsed: true)],
          ),
        ]) {
          final data = ListFileService.parse(content, kind: kind);
          expect(data.period?.start, start);
          expect(data.period?.end, end);
          expect(data.items, ['항목']);
          expect(data.runRecords, {'2026-11-29': 1});
        }
      }
      final none = ListFileService.serialize(
        kind: kind,
        title: '일정',
        items: ['항목'],
        runRecords: const {},
        period: ListPeriod(),
      );
      expect(none, isNot(contains(ListPeriod.linePrefix)));
      expect(ListFileService.parse(none, kind: kind).period, isNull);
    });
  }

  // 2026-11-30: 목표수량은 [TARGET] 줄. 날짜가 없어도 남고, 0이면 줄이 없다
  for (final kind in ListFileKind.values) {
    test('${kind.name} 목표수량 저장·읽기·접기 저장 뒤에도 유지', () {
      for (final end in [null, DateTime(2026, 12, 31)]) {
        final text = ListFileService.serialize(
          kind: kind,
          title: '일정',
          items: ['항목'],
          runRecords: {'2026-11-29': 1},
          period: ListPeriod(end: end, target: 30, targetName: ' 쇼츠 100개 '),
        );
        final folded = ListFileService.applyFoldState(
          text,
          kind: kind,
          screenItems: [(text: '항목', collapsed: true)],
        );
        for (final content in [text, folded]) {
          final data = ListFileService.parse(content, kind: kind);
          expect(data.period?.target, 30);
          expect(data.period?.targetName, '쇼츠 100개');
          expect(data.period?.end, end);
          expect(data.items, ['항목']);
          expect(data.runRecords, {'2026-11-29': 1});
        }
      }
      expect(ListPeriod().toLine(), '');
      final p = ListPeriod()..changeTarget(-1);
      expect(p.target, 0);
      p.changeTarget(ListPeriod.maxTarget + 1);
      expect(p.target, ListPeriod.maxTarget);
      p.clear();
      expect(p.target, 0);
    });
  }

  // 2026-11-30: 숫자가 바뀐 카운터만 저장할 때 날짜가 바뀐다
  for (final kind in ListFileKind.values) {
    test('${kind.name} 카운터 날짜: 바뀐 쪽만 오늘, 접기 저장 뒤에도 유지', () {
      final old = DateTime(2026, 11, 20);
      final now = DateTime(2026, 11, 30);
      final period = ListPeriod()..startTracking(runTotal: 5, fileDate: old);
      expect(period.toSave(runTotal: 5, now: now).runDate, old);
      final saved = period.toSave(runTotal: 6, now: now);
      expect((saved.runDate, saved.targetDate), (now, old));
      expect(period.runDate, old, reason: '저장에 성공하기 전에는 그대로');
      // 저장하는 동안 바꾼 목표수량은 지켜지고, 다음 저장 때 바뀐 것으로 본다
      period
        ..changeTarget(1)
        ..markSaved(saved);
      expect(period.target, 1);
      final next = period.toSave(runTotal: 6, now: DateTime(2026, 12, 1));
      expect((next.runDate, next.targetDate), (now, DateTime(2026, 12, 1)));

      final noDates = ListPeriod().toSave(runTotal: 0, now: now);
      for (final p in [saved, noDates]) {
        final text = ListFileService.serialize(
          kind: kind,
          title: '일정',
          items: ['항목'],
          runRecords: const {},
          period: p,
        );
        final folded = ListFileService.applyFoldState(
          text,
          kind: kind,
          screenItems: [(text: '항목', collapsed: true)],
        );
        for (final content in [text, folded]) {
          final data = ListFileService.parse(content, kind: kind);
          expect(data.items, ['항목']);
          // 날짜 줄이 있으면 파일 저장 날짜로 바꾸지 않는다
          data.period!.startTracking(runTotal: 0, fileDate: DateTime(2027));
          expect(data.period!.runDate, p.runDate);
          expect(data.period!.targetDate, p.targetDate);
        }
      }
    });
  }

  test('남은 일수 글: D-n / D-Day / D+n / 끝 날짜 없으면 -', () {
    final today = DateTime(2026, 11, 29, 23, 59);
    expect(
      ListPeriod(end: DateTime(2026, 12, 11)).daysLeftLabel(today),
      'D-12',
    );
    expect(
      ListPeriod(end: DateTime(2026, 11, 29)).daysLeftLabel(today),
      'D-Day',
    );
    expect(ListPeriod(end: DateTime(2026, 11, 26)).daysLeftLabel(today), 'D+3');
    expect(ListPeriod().daysLeftLabel(today), '-');
    expect(ListPeriod.dateLabel(DateTime(2026, 1, 5)), '2026.01.05');
  });
}
