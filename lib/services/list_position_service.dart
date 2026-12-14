import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// 리스트 파일마다 마지막으로 선택한 항목 위치 (v1.19.0 사용자 지시 "최종 선택했던 위치를 기록하고 다음에 같은 파일을
/// 열면 그 위치를 선택 상태로, 순서를 바꾸지 말고 스크롤 이동"). 두 리스트 공통.
/// 리스트 txt는 건드리지 않고 문서/FlowSettings/list_positions.json에 {파일 경로: {i: 번호, t: 글}}로 둔다.
class ListPositionService {
  static const String folderName = 'FlowSettings';
  static const String fileName = 'list_positions.json';

  /// 기억하는 파일 수 (넘으면 오래된 것부터 지움)
  static const int maxFiles = 200;

  /// 테스트에서 저장 위치를 바꿀 때 쓴다.
  static Directory? overrideDirectory;

  static Future<File> _file() async {
    final base = overrideDirectory ?? await getApplicationDocumentsDirectory();
    return File('${base.path}/$folderName/$fileName');
  }

  static Map<String, dynamic> _read(File file) {
    try {
      if (!file.existsSync()) return {};
      final data = jsonDecode(file.readAsStringSync());
      return data is Map<String, dynamic> ? data : {};
    } on FormatException {
      return {};
    }
  }

  static String _key(String path) => path.replaceAll('/', '\\').toLowerCase();

  static Future<void> save(String path, int index, String text) async {
    try {
      final file = await _file();
      final all = _read(file)..remove(_key(path));
      all[_key(path)] = {'i': index, 't': text};
      while (all.length > maxFiles) {
        all.remove(all.keys.first);
      }
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(jsonEncode(all));
    } catch (e) {
      debugPrint('리스트 위치 저장 에러: $e');
    }
  }

  /// 기억한 항목 번호, 없으면 null. 저장하지 않은 순서 바꾸기·추가로 번호가 어긋났으면 글이 같은 항목 중 가까운 것.
  static Future<int?> load(String path, List<String> texts) async {
    try {
      final saved = _read(await _file())[_key(path)];
      if (saved is! Map || saved['i'] is! int || texts.isEmpty) return null;
      final int index = saved['i'];
      final same = [
        for (var i = 0; i < texts.length; i++)
          if (texts[i] == saved['t']) i,
      ]..sort((a, b) => (a - index).abs().compareTo((b - index).abs()));
      return same.isNotEmpty ? same.first : index.clamp(0, texts.length - 1);
    } catch (e) {
      debugPrint('리스트 위치 읽기 에러: $e');
      return null;
    }
  }
}
