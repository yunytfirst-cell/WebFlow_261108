import 'package:flow/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('타이머 기본 시간 = 3:00:00 (v1.20.1)', () {
    expect(MainArea.defaultTimerSeconds, 3 * 3600);
  });
}
