import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Trip 모드 창문 안 영상(설정 '여행배경') 경로를 문서 폴더의
/// FlowSettings/trip_background.json에 저장한다. 없거나 깨졌으면 빈 경로.
class TripBackgroundSettings {
  static const String folderName = 'FlowSettings';
  static const String fileName = 'trip_background.json';
  static const String pathKey = 'videoPath';

  /// 테스트에서 저장 위치를 바꿀 때 쓴다.
  static Directory? overrideDirectory;

  static Future<File> _file() async {
    final base =
        overrideDirectory ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/$folderName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$fileName');
  }

  static Future<String> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return '';
      final data = jsonDecode(await file.readAsString());
      final path = data is Map ? data[pathKey] : null;
      return path is String ? path : '';
    } catch (e) {
      debugPrint('여행배경 설정 로드 에러: $e');
      return '';
    }
  }

  static Future<void> save(String path) async {
    try {
      final file = await _file();
      await file.writeAsString(jsonEncode({pathKey: path}));
    } catch (e) {
      debugPrint('여행배경 설정 저장 에러: $e');
    }
  }
}
