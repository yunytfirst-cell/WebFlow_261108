import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../widgets/focus_mode/focus_mode_steps.dart';

/// 집중모드 안내 글(설정 '초집중문장')을 문서 폴더의
/// FlowSettings/초집중문장.txt에서 읽고 쓴다 (2026-12-07 사용자 지시).
/// 형식: 빈 줄이 한 장을 나눈다. 한 장 안의 줄바꿈은 화면에서도 줄바꿈.
/// 파일이 없으면 기본 글(focusModeSteps)로 만들고, 비었거나 깨졌으면 기본 글을 쓴다.
class FocusTextSettings {
  static const String folderName = 'FlowSettings';
  static const String fileName = '초집중문장.txt';

  /// 테스트에서 저장 위치를 바꿀 때 쓴다.
  static Directory? overrideDirectory;

  static Future<Directory> folder() async {
    final base =
        overrideDirectory ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/$folderName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<File> file() async =>
      File('${(await folder()).path}/$fileName');

  /// 텍스트를 장 목록으로 나눈다. 빈 줄(공백만 있는 줄 포함)이 경계.
  static List<String> parse(String text) => text
      .replaceAll('\r\n', '\n')
      .split(RegExp(r'\n[ \t]*\n'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  /// 장 목록을 파일 텍스트로 만든다(장 사이 빈 줄 하나).
  static String format(List<String> steps) => '${steps.join('\n\n')}\n';

  /// 파일 텍스트를 읽는다. 없으면 기본 글로 파일을 만든다.
  static Future<String> loadText() async {
    try {
      final f = await file();
      if (!await f.exists()) {
        final text = format(focusModeSteps);
        await f.writeAsString(text);
        return text;
      }
      return await f.readAsString();
    } catch (e) {
      debugPrint('초집중문장 로드 에러: $e');
      return format(focusModeSteps);
    }
  }

  /// 화면에 보여 줄 장 목록. 비었으면 기본 글.
  static Future<List<String>> loadSteps() async {
    final steps = parse(await loadText());
    return steps.isEmpty ? focusModeSteps : steps;
  }

  static Future<void> saveText(String text) async {
    try {
      await (await file()).writeAsString(text);
    } catch (e) {
      debugPrint('초집중문장 저장 에러: $e');
    }
  }
}
