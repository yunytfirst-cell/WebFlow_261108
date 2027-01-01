---
name: flow-window
description: Flow 앱 창(윈도우)의 처음 크기·위치·최소 크기·제목·투명 설정을 만들거나 고칠 때 먼저 불러온다. lib/engine/desktop_window.dart(WindowOptions, 전체 화면, 투명), lib/engine/window_fit.dart, "창이 화면보다 커", "창 크기", "창 위치", "모니터" 요청에 사용한다.
---

# Flow 창 크기·위치 규칙

사용자 지시(2026-11-21): **실행한 창이 모니터보다 크면 제목줄이 화면 밖으로 나가 마우스로 옮길 수 없다. 창은 항상 보여줄 모니터 화면보다 작게 띄운다.**

## 목표 원칙 (02.Project 공통, 사용자 지시 2026-12-10) — 원본 `C:\AppProject\02.Project\목표원칙.md`
- 목표: 사용자와 함께 앱·웹을 수익화해 **캐시** 확보 — ①정확한 고객 ②필요한 것·페인포인트 ③경쟁사 잠재고객·틈새 ④틈새 1등 앱 ⑤탁월한 마케팅.
- 찾기로 끝내지 않는다: 만들었을 때 효과를 **수치화**(고객 수·전환율·매출·비용·마진, 근거·가정 표시). **마진 50% 이상이 아니면 만들지 않는다.**
- **공통 규칙(Mother)**: 시작 전 `C:\AppProject\02.Project\Mother\.claude\skills\project-common\SKILL.md`를 읽고 따른다 — 저장 용량 관리(사진·영상·자료 1GB 넘으면 오래된 것부터 D:\AppProjectData\<프로젝트>로, 코드는 안 옮김: `용량정리.py` 실행) 등.


## 규칙

1. 원하는 크기는 `kDesiredWindowSize = 650x900` (논리 픽셀). 고정값으로 바로 쓰지 않는다.
2. 처음 띄울 때 주 모니터의 **작업 영역**(작업표시줄 제외)을 `screen_retriever`의 `getPrimaryDisplay()` → `visiblePosition`/`visibleSize`로 읽는다. 이 값은 Windows에서 이미 배율(DPI)로 나눈 논리 픽셀이라 window_manager와 단위가 같다.
3. **크기는 연결된 모니터 중 가장 작은 작업 영역 기준**: `getAllDisplays()`의 visibleSize로 `fitToSmallestScreen()` (가로·세로 각각 90%). 주 모니터만 보면 큰 모니터에서 띄운 창을 작은 모니터로 옮길 때 다시 넘친다(v1.1.2에서 실제로 겪음: 2560x1440 주 모니터에서는 맞았지만 1920x1080 보조 모니터 작업 영역 1020px보다 창이 1125px로 컸음).
4. 위치는 `fitWindowToScreen()`(`lib/engine/window_fit.dart`)으로 주 모니터 작업 영역에 놓는다:
   - 가로·세로 각각 작업 영역의 **90%**를 넘지 않게 줄인다.
   - 작업 영역 가운데에 놓되, **top은 작업 영역 top보다 위로 가지 않는다**(제목줄 보장).
5. 최소 크기 `kMinWindowSize = 300x500`도 `fitMinimumSize()`로 맞춘 크기보다 크지 않게 줄인다(최소 크기가 모니터보다 크면 다시 넘친다).
6. `lib/engine/desktop_window.dart` `DesktopWindow.open`: `WindowOptions(center: false, size: 맞춘 크기)` → `waitUntilReadyToShow` 안에서 `setBounds(맞춘 Rect)` 후 show. `center: true`를 쓰지 않는다(크기 맞춘 뒤 위치를 직접 정함).
7. 모니터 정보를 못 읽으면(예외) 작업 영역 1280x680으로 가정해 맞춘다.
8. 창 제목은 `Flow v<버전>` (flow-versioning).

## 검사

- `test/window_fit_test.dart`: 큰 모니터는 650x900 그대로, 1920x1080 배율 150%(작업 영역 1280x680)에서는 높이 612, 창 전체가 작업 영역 안, 최소 크기 축소, 여러 모니터면 가장 작은 모니터 기준(125% 배율 1920x1080 → 높이 734).
- 창 크기 규칙을 바꾸면 이 테스트도 함께 고친다.

## 실제 창 확인법 (실행 후 바로)

```
powershell: SetProcessDPIAware 후 GetWindowRect(flow 창) 와 [Screen]::AllScreens WorkingArea 비교 (물리 픽셀)
```
창 높이가 **모든** 모니터 작업 영역 높이보다 작아야 한다.

## 모니터 확인법 (디버깅)

```
powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.Screen]::AllScreens | % { $_.DeviceName + ' ' + $_.Bounds + ' work ' + $_.WorkingArea }"
```
(이 PC: 2560x1440 주 모니터 + 1920x1080 두 대, 2026-11-21. 표시 값은 프로세스 DPI 인식에 따라 물리/논리가 섞일 수 있음)

## 멀티 모니터에서 영상 멈춤 (2026-12-07 사용자 지시 "모니터를 이동하면 화면이 정지된다", v1.14.3)

- **증상**: 창을 다른 모니터로 옮기면 배경 영상과 Trip 창문 영상이 멈춘다. 앱 전체는 멈추지 않는다. 주 모니터로 돌아와도 계속 멈춰 있다.
- **원인**: video_player_win(2.3.x)의 DX11 렌더러(`Presenter::CheckDeviceState → SetVideoMonitor`)가 모니터가 바뀌면 D3D 장치를 새로 만든다. 그 뒤로 Flutter 텍스처에 프레임을 보내지 못한다.
  - 배율(DPI) 문제가 아니다. 이 PC는 세 모니터 모두 DPI 120이다.
  - 처음부터 그 모니터에서 만든 재생기는 잘 돈다.
- **해결**: `lib/engine/monitor_tracker.dart`의 `MonitorTracker`가 모니터 변경을 감지한다. 모니터가 바뀌면 main.dart `_reloadVideosAfterMonitorChange`가 재생기를 **새로 만들고 보던 위치부터 이어서** 재생한다.
  - 배경 영상: `_updateBackground(resume: true)`.
  - Trip 창문: `_videoReloadToken`을 늘려 `TripWindow.reloadToken`으로 넘기면 `_load(resume: true)`를 부른다.
- **감지 방법**:
  - `onWindowMove`/`onWindowMoved` 이벤트가 오면 0.4초 뒤에 한 번 확인한다.
  - **2초마다**도 확인한다. window_manager는 마우스로 끌 때(WM_MOVING·WM_EXITSIZEMOVE)만 이벤트를 보내서, Win+Shift+화살표나 SetWindowPos로 옮기면 이벤트가 없기 때문이다.
- **모니터 구분**: `screen_retriever`의 `Display.id`는 Windows에서 **모두 0**이다(실측). 그래서 작업 영역 왼쪽 위 좌표(`MonitorTracker.keyOf`)로 구분하고, 창 가운데가 든 모니터를 고른다(`indexContaining`, 없으면 가장 가까운 모니터).
- **재현·확인** (`tools/win_probe.ps1`, PowerShell. 좌표는 물리 픽셀):
  1. 앱을 실행한다.
  2. v1.14.6부터 앱은 Trip으로 시작하므로 클릭이 필요 없다(예전에는 `win_probe.ps1 click 385 76`을 4번 눌러 Trip으로 바꿨다). **클릭이 자주 빠진다**(SLIM이나 TIMELINE에서 멈춘 적이 있음). 그래서 `shot`으로 모드 이름을 확인하고, 모자란 만큼 더 누른다.
  3. `move X Y`로 창을 옮기고, 7초 뒤 1.5초 간격으로 `shot`을 두 장 찍는다.
  4. 창 가운데 영역 픽셀이 얼마나 바뀌었는지 센다. 0이면 멈춘 것, 약 2000이면 재생 중이다.
  - 이 PC 모니터: 주 모니터 (0,0) 2560×1440, 아래 모니터 (0,1440) 1920×1080, 왼쪽 세로 모니터 (-1080,0) 1080×1920.
  - 사용자의 스티커 메모 창이 주 모니터 Flow 창을 가릴 수 있다. 그 창은 건드리지 말고 Flow를 아래 모니터(300 1500)로 옮겨서 찍는다.
  - 옮길 위치: 주 모니터 873 231, 아래 모니터 300 1500, 왼쪽 모니터 -900 300.
- 테스트: `test/monitor_tracker_test.dart` (모니터 고르기, 구분 값).
