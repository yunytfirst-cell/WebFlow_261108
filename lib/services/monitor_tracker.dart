import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

/// 창이 다른 모니터로 옮겨졌는지 알려준다 (2026-12-07 사용자 지시 "멀티 모니터에서
/// 모니터를 옮기면 화면이 정지된다").
///
/// 원인: video_player_win의 DX11 렌더러는 창이 다른 모니터로 가면 D3D 장치를 새로
/// 만드는데, 그 뒤 Flutter 텍스처로 프레임을 보내지 못해 영상이 멈춘다(앱 전체는 안 멈춤,
/// 주 모니터로 돌아와도 계속 멈춤). 그래서 모니터가 바뀌면 영상 재생기를 새로 만든다.
class MonitorTracker {
  /// 창 이동이 멈춘 뒤 이만큼 기다렸다가 한 번만 검사한다.
  static const Duration settleDelay = Duration(milliseconds: 400);

  /// window_manager는 마우스로 끌 때(WM_MOVING·WM_EXITSIZEMOVE)만 이동 이벤트를 보낸다.
  /// Win+Shift+화살표나 프로그램으로 옮기면 이벤트가 없으므로 이 간격으로도 확인한다.
  static const Duration pollInterval = Duration(seconds: 2);

  final VoidCallback onMonitorChanged;
  Timer? _timer;
  Timer? _poll;
  String? _lastKey;

  MonitorTracker({required this.onMonitorChanged});

  /// 점 [p]가 들어 있는 영역의 순서. 어디에도 없으면 가운데가 가장 가까운 영역.
  static int? indexContaining(Offset p, List<Rect> rects) {
    if (rects.isEmpty) return null;
    for (var i = 0; i < rects.length; i++) {
      if (rects[i].contains(p)) return i;
    }
    var best = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < rects.length; i++) {
      final d = (rects[i].center - p).distanceSquared;
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  /// 모니터를 구분하는 값 (작업 영역 왼쪽 위 좌표).
  static String keyOf(Rect r) => '${r.left.round()},${r.top.round()}';

  /// 지금 창 가운데가 있는 모니터의 구분 값.
  static Future<String?> currentDisplayKey() async {
    try {
      final bounds = await windowManager.getBounds();
      final displays = await screenRetriever.getAllDisplays();
      final rects = [
        for (final d in displays)
          (d.visiblePosition ?? Offset.zero) & (d.visibleSize ?? d.size),
      ];
      final i = indexContaining(bounds.center, rects);
      // Display.id는 Windows에서 모니터 모두 0으로 와서(2026-12-07 실측) 구분이 안 된다.
      // 그래서 모니터 작업 영역 왼쪽 위 좌표로 구분한다.
      return i == null ? null : keyOf(rects[i]);
    } catch (e) {
      debugPrint('모니터 확인 에러: $e');
      return null;
    }
  }

  /// 앱 시작 때 지금 모니터를 기억한다.
  Future<void> start() async {
    _lastKey = await currentDisplayKey();
    _poll?.cancel();
    _poll = Timer.periodic(pollInterval, (_) => _check());
  }

  Future<void> _check() async {
    final id = await currentDisplayKey();
    if (id == null) return;
    final changed = _lastKey != null && id != _lastKey;
    _lastKey = id;
    if (changed) onMonitorChanged();
  }

  /// 창이 움직일 때마다 부른다. 움직임이 멈추면 모니터가 바뀌었는지 한 번 본다.
  void windowMoved() {
    _timer?.cancel();
    _timer = Timer(settleDelay, _check);
  }

  void dispose() {
    _timer?.cancel();
    _poll?.cancel();
  }
}
