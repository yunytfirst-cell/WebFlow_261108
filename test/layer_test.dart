import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// lib 3구역 경계 (2027-01-01 사용자 지시 "3종류로 분리해라"): 클라이언트 → 코어엔진 → 공통 한 방향.
/// import 경로를 실제 파일로 풀어서 검사하므로 상대 경로·package:flow 모두 걸린다.
void main() {
  Iterable<File> dartFiles(String zone) => Directory('lib/$zone')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'));
  String slash(String path) => path.replaceAll(r'\', '/');

  /// [file]이 import·export 하는 lib 안 파일 경로들
  Iterable<String> targets(File file) =>
      RegExp(r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''', multiLine: true)
          .allMatches(file.readAsStringSync())
          .map((m) => m[1]!)
          .where((u) => u.startsWith('package:flow/') || !u.contains(':'))
          .map((u) => u.startsWith('package:flow/')
              ? 'lib/${u.substring('package:flow/'.length)}'
              : Uri.parse(slash(file.path)).resolve(u).path);

  List<String> crossing(String zone, List<String> banned) => [
    for (final f in dartFiles(zone))
      for (final t in targets(f))
        if (banned.any((b) => t.startsWith('lib/$b'))) '${slash(f.path)} → $t',
  ];

  test('세 구역에 파일이 있고 그 밖에는 main·app_version만 있다', () {
    for (final zone in ['client', 'engine', 'common']) {
      expect(dartFiles(zone), isNotEmpty, reason: zone);
    }
    final others = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => slash(f.path))
        .where((p) => !RegExp('^lib/(client|engine|common)/').hasMatch(p));
    expect(others, unorderedEquals(['lib/main.dart', 'lib/app_version.dart']));
  });

  test('코어엔진은 클라이언트·main을 import하지 않는다', () {
    expect(crossing('engine', ['client/', 'main.dart']), isEmpty);
  });

  test('공통은 클라이언트·코어엔진·main을 import하지 않는다', () {
    expect(crossing('common', ['client/', 'engine/', 'main.dart']), isEmpty);
  });

  test('클라이언트에 직접 저장·창 조종이 남지 않는다', () {
    // File을 받는 그림·영상 위젯에 넘기려고 경로를 감싸기만 하는 곳 (쓰기 없음)
    const fileAllowed = {
      'lib/client/background_engine.dart', // Image.file(File)
      'lib/client/modes/trip_window.dart', // VideoPlayerController.file(File), 있는지 확인
    };
    final direct = RegExp(r'(?<![\w.])(?:File|Directory)\(');
    final never = RegExp(
      r'writeAs(?:String|Bytes)|openWrite|windowManager|screenRetriever|package:path_provider/',
    );
    final bad = [
      for (final f in dartFiles('client'))
        if (never.hasMatch(f.readAsStringSync()) ||
            (direct.hasMatch(f.readAsStringSync()) &&
                !fileAllowed.contains(slash(f.path))))
          slash(f.path),
    ];
    expect(bad, isEmpty);
  });
}
