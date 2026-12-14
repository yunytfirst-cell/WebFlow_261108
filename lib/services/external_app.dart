import 'dart:io';

/// 메모장·탐색기 같은 바깥 프로그램 열기 (v1.19.0 사용자 지시 "실행 중 도스창이 뜨지 않게").
/// detached = 윈도우 DETACHED_PROCESS: 콘솔(도스창)을 만들지 않고, 앱을 닫아도 연 창은 남는다.
/// 바깥 프로그램은 반드시 이것으로 연다 (Process.run·start 직접 쓰지 않기 — test/external_app_test.dart가 검사).
class ExternalApp {
  static Future<void> open(String exe, [List<String> args = const []]) =>
      Process.start(exe, args, mode: ProcessStartMode.detached);
}
