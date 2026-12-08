import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flow/app_version.dart';

void main() {
  test('app_version.dart와 pubspec.yaml 버전이 같다', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(match!.group(1), '$appVersion+$appBuild');
  });

  test('CHANGELOG.md 맨 위 버전이 현재 버전이다', () {
    final log = File('CHANGELOG.md').readAsStringSync();
    final first = RegExp(r'^## \[?(\d+\.\d+\.\d+)', multiLine: true).firstMatch(log);
    expect(first, isNotNull);
    expect(first!.group(1), appVersion);
  });

  test('CHANGELOG.md 맨 위 날짜 = appDate, 버전 표시는 v번호_날짜, 버전관리.txt 맨 위 최근 수정사항도 같다 (v1.17.2)', () {
    final log = File('CHANGELOG.md').readAsStringSync();
    final first = RegExp(r'^## \S+ \(\+\d+\) — (\d{4}-\d{2}-\d{2})', multiLine: true).firstMatch(log);
    expect(first?.group(1), appDate);
    expect(appVersionDateLabel, 'v${appVersion}_$appDate');
    final notes = File('버전관리.txt').readAsStringSync();
    final latest = RegExp(r'^(v\d+\.\d+\.\d+_\d{4}-\d{2}-\d{2})', multiLine: true).firstMatch(notes);
    expect(latest?.group(1), appVersionDateLabel);
    // 칸 순서: 수정사항 → 최근 수정사항 → 수정진행완료
    final a = notes.indexOf('**[수정사항]'), b = notes.indexOf('**[최근 수정사항]'), c = notes.indexOf('**[수정진행완료]**');
    expect(a >= 0 && a < b && b < c, isTrue);
  });
}

