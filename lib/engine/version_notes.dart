import 'dart:io';
import 'package:flutter/foundation.dart';
import 'external_app.dart';

/// 프로젝트 폴더의 `버전관리.txt`(사용자 메모: 수정사항 → 최근 수정사항 → 수정진행완료)를 연다 (v1.17.2).
/// 바탕화면 바로가기 앱은 문서\FlowApp에서 실행되어 프로젝트 폴더를 모르므로 경로를 고정한다(사용자 선택).
class VersionNotes {
  static const String filePath =
      r'C:\AppProject\02.Project\01.FlowWork_260201\flow\버전관리.txt';

  /// 메모장으로 파일만 연다 (v1.18.4 사용자 지시 "버전 버튼을 누르면 파일만 열리게, 폴더를 열지 말 것").
  /// 파일이 없거나 윈도우가 아니면 false.
  static Future<bool> open() async {
    if (kIsWeb || !Platform.isWindows || !File(filePath).existsSync()) {
      return false;
    }
    try {
      await ExternalApp.open('notepad.exe', [filePath]);
      return true;
    } catch (e) {
      debugPrint('버전관리.txt 열기 에러: $e');
      return false;
    }
  }
}
