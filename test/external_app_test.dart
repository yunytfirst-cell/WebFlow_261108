import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// v1.19.0 사용자 지시 "실행 중 도스창이 뜨지 않게": 바깥 프로그램은 ExternalApp(콘솔 없는 실행)으로만 연다.
void main() {
  test('lib 안에서 Process를 직접 실행하지 않는다', () {
    final bad = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('external_app.dart'))
        .where((f) => RegExp(r'Process\.(run|start|runSync)\(').hasMatch(f.readAsStringSync()));
    expect(bad.map((f) => f.path), isEmpty);
  });
}
