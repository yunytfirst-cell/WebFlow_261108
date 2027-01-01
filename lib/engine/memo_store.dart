import 'dart:io';
import 'dart:ui' show Offset;
import 'package:path_provider/path_provider.dart';
import '../common/memo_node.dart';

/// 메모 보드(사용자가 고른 txt)와 메모장(문서/memo_data.txt) 파일 읽고 쓰기.
/// 두 형식은 칸 순서가 다르다: 보드 = ID|너비|높이|X|Y|글, 메모장 = ID|X|Y|너비|높이|글.
class MemoStore {
  /// 보드를 [BoardData.filePath]에 저장한다.
  static Future<void> saveBoard(BoardData board) async {
    final file = File(board.filePath!);
    StringBuffer content = StringBuffer();

    // 보드 제목 저장
    content.writeln("BOARD_TITLE|${board.title}");
    // 헤더 저장 (순서 고정: ID, 너비, 높이, X, Y, 텍스트)
    content.writeln("ID|WIDTH|HEIGHT|X|Y|TEXT");

    for (var node in board.nodes) {
      content.writeln(node.toTxtRow());
    }

    await file.writeAsString(content.toString());
  }

  /// 보드 파일을 읽는다. 빈 파일이면 null.
  static Future<({String title, List<MemoNode> nodes})?> loadBoard(
    String path,
  ) async {
    final lines = await File(path).readAsLines();

    if (lines.isEmpty) return null;

    String title = "불러온 보드";
    List<MemoNode> loadedNodes = [];

    for (var line in lines) {
      if (line.startsWith("BOARD_TITLE|")) {
        title = line.split('|')[1];
        continue;
      }

      List<String> p = line.split('|');
      // 헤더 제외, 정확히 6개 데이터가 있는 행만 파싱
      if (p.length == 6 && p[0] != "ID") {
        loadedNodes.add(MemoNode(
          id: p[0],
          width: double.parse(p[1]),
          height: double.parse(p[2]),
          position: Offset(double.parse(p[3]), double.parse(p[4])),
          text: p[5].replaceAll('\\n', '\n'), // 치환된 줄바꿈 복원
        ));
      }
    }
    return (title: title, nodes: loadedNodes);
  }

  static Future<File> _padFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/memo_data.txt');
  }

  /// 메모장 줄들을 저장한다. [lines]는 파일 위치를 안 뒤(쓰기 직전)에 부른다.
  static Future<void> savePad(Iterable<String> Function() lines) async {
    final file = await _padFile();
    StringBuffer buffer = StringBuffer();
    for (var line in lines()) {
      buffer.writeln(line);
    }
    await file.writeAsString(buffer.toString());
  }

  /// 메모장 줄들. 파일이 없으면 null.
  static Future<List<String>?> loadPad() async {
    final file = await _padFile();
    return await file.exists() ? await file.readAsLines() : null;
  }
}
