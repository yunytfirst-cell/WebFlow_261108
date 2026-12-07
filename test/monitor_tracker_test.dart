import 'dart:ui';

import 'package:flow/services/monitor_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

/// 멀티 모니터 (2026-12-07): 창 가운데가 어느 모니터에 있는지 찾는다.
/// 이 PC처럼 왼쪽 세로 모니터(음수 x), 주 모니터, 아래 모니터가 있는 배치.
void main() {
  const rects = [
    Rect.fromLTWH(-864, 0, 864, 1536),
    Rect.fromLTWH(0, 0, 2048, 1152),
    Rect.fromLTWH(0, 1152, 1536, 864),
  ];

  test('창 가운데가 들어 있는 모니터를 고른다', () {
    expect(MonitorTracker.indexContaining(const Offset(1000, 500), rects), 1);
    expect(MonitorTracker.indexContaining(const Offset(-400, 800), rects), 0);
    expect(MonitorTracker.indexContaining(const Offset(700, 1500), rects), 2);
  });

  test('어디에도 없으면 가장 가까운 모니터, 모니터가 없으면 null', () {
    expect(MonitorTracker.indexContaining(const Offset(3000, 600), rects), 1);
    expect(MonitorTracker.indexContaining(const Offset(0, 0), const []), isNull);
  });
  test('모니터 구분 값은 작업 영역 왼쪽 위 좌표 (Display.id는 Windows에서 모두 0)', () {
    expect(MonitorTracker.keyOf(rects[0]), '-864,0');
    expect(MonitorTracker.keyOf(rects[2]), '0,1152');
    expect(MonitorTracker.keyOf(rects[1]), isNot(MonitorTracker.keyOf(rects[2])));
  });
}
