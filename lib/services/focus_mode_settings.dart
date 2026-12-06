import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// 집중모드 켜기/끄기 설정을 문서 폴더의 FlowSettings/focus_mode.json에 저장한다.
/// 파일이 없거나 깨졌으면 꺼짐(false)으로 본다.
class FocusModeSettings {
  static const String folderName = 'FlowSettings';
  static const String fileName = 'focus_mode.json';
  static const String enabledKey = 'enabled';

  /// 테스트에서 저장 위치를 바꿀 때 쓴다.
  static Directory? overrideDirectory;

  static Future<File> _file() async {
    final base =
        overrideDirectory ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/$folderName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$fileName');
  }

  static Future<bool> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return false;
      final data = jsonDecode(await file.readAsString());
      return data is Map && data[enabledKey] == true;
    } catch (e) {
      debugPrint('집중모드 설정 로드 에러: $e');
      return false;
    }
  }

  static Future<void> save(bool enabled) async {
    try {
      final file = await _file();
      await file.writeAsString(jsonEncode({enabledKey: enabled}));
    } catch (e) {
      debugPrint('집중모드 설정 저장 에러: $e');
    }
  }
}
