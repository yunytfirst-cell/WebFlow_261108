import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';
import 'window_fit.dart';

/// 데스크톱 앱 창: 처음 띄우기·전체 화면·투명. (창 이벤트 WindowListener와 화면 상태는 main.dart)
class DesktopWindow {
  static bool get isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  /// 앱 시작 때 창을 모니터에 맞춰 띄운다.
  static Future<void> open({required String title}) async {
    await windowManager.ensureInitialized();
    // 창이 모니터보다 크면 제목줄이 화면 밖으로 나가 마우스로 옮길 수 없다 → 작업 영역에 맞춘다.
    final Rect bounds = await _initialBounds();
    WindowOptions windowOptions = WindowOptions(
      size: bounds.size,
      center: false,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
      minimumSize: fitMinimumSize(kMinWindowSize, bounds.size),
      title: title,
    );
    // 창이 준비되기를 기다리지 않는다(바로 runApp)
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setBounds(bounds);
      await windowManager.setHasShadow(false);
      await windowManager.show();
      await windowManager.focus();
    });
  }

  /// 처음 창 위치·크기 (논리 픽셀). 크기는 가장 작은 모니터 작업 영역(작업표시줄 제외)에 맞추고,
  /// 위치는 주 모니터 가운데. 어느 모니터로 옮겨도 화면보다 크지 않다.
  static Future<Rect> _initialBounds() async {
    try {
      final display = await screenRetriever.getPrimaryDisplay();
      final all = await screenRetriever.getAllDisplays();
      final Offset pos = display.visiblePosition ?? Offset.zero;
      final Size size = display.visibleSize ?? display.size;
      final Size desired = fitToSmallestScreen(
        kDesiredWindowSize,
        all.map((d) => d.visibleSize ?? d.size),
      );
      return fitWindowToScreen(desired: desired, workArea: pos & size);
    } catch (_) {
      // 모니터 정보를 못 읽으면 작은 화면(1280x680)에도 들어가는 크기로 띄운다.
      return fitWindowToScreen(
        desired: kDesiredWindowSize,
        workArea: const Rect.fromLTWH(0, 0, 1280, 680),
      );
    }
  }

  static Future<bool> isFullScreen() => windowManager.isFullScreen();
  static Future<void> setFullScreen(bool on) => windowManager.setFullScreen(on);

  /// 창 배경을 다시 투명하게 (최대화·크기 변경 뒤마다 main.dart가 부른다)
  static Future<void> makeTransparent() async {
    await windowManager.setBackgroundColor(Colors.transparent);
    await windowManager.setHasShadow(false);
  }
}
