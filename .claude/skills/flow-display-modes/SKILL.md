---
name: flow-display-modes
description: Flow 메인 화면 표시 모드(normal·infoBar·timeline·slim·trip)와 Trip 모드 비행기 창문·설정 '여행배경'(TripView 영상)을 만들거나 고칠 때 먼저 불러온다. lib/common/display_mode.dart, lib/client/modes/, trip_background_settings.dart, "모드", "Slim", "Trip", "비행기 창", "여행배경" 요청에 사용한다.
---

# Flow 표시 모드

## 목표 원칙 (02.Project 공통, 사용자 지시 2026-12-10) — 원본 `C:\AppProject\02.Project\목표원칙.md`
- 목표: 사용자와 함께 앱·웹을 수익화해 **캐시** 확보 — ①정확한 고객 ②필요한 것·페인포인트 ③경쟁사 잠재고객·틈새 ④틈새 1등 앱 ⑤탁월한 마케팅.
- 찾기로 끝내지 않는다: 만들었을 때 효과를 **수치화**(고객 수·전환율·매출·비용·마진, 근거·가정 표시). **마진 50% 이상이 아니면 만들지 않는다.**
- **공통 규칙(Mother)**: 시작 전 `C:\AppProject\02.Project\Mother\.claude\skills\project-common\SKILL.md`를 읽고 따른다 — 저장 용량 관리(사진·영상·자료 1GB 넘으면 오래된 것부터 D:\AppProjectData\<프로젝트>로, 코드는 안 옮김: `용량정리.py` 실행) 등.

## 모드 순서 (lib/common/display_mode.dart)
`trip → normal → infoBar → timeline → slim` (v1.14.6 사용자 지시 "trip 모드를 1번 순서로"). 상단바 모드 버튼(`_toggleDisplayMode`)이 `values` 순서로 돌고, **앱은 `DisplayMode.values.first`(trip)로 시작**한다(사용자 선택). 모드 번호는 저장하지 않아 순서를 바꿔도 예전 파일과 상관없다. 테스트가 순서 전체를 검사한다.
새 모드는 원하는 순서 자리에 넣고, main.dart의 `switch (_currentMode)`에 case를 꼭 넣는다(빠뜨리면 analyze 에러).

| 모드 | 화면 | 파일 |
|---|---|---|
| normal | 큰 시계 | normal_mode_view.dart |
| infoBar | 상단 정보바 | info_bar_mode_view.dart |
| timeline | 타임라인 | timeline_mode_view.dart |
| slim | 타이머 시작 60초 뒤부터 카운터 숫자 + 큰 원 버튼 + CLICK TO COUNT + 사운드·리셋. 그 전에는 normal 화면 | slim_mode_view.dart |
| trip | 가운데 **비행기 창문만**(v1.14.1부터 CLICK TO COUNT·사운드·리셋 없음). 창문 클릭 = 카운트 +1. 창문 폭 = min(가로×0.95, 세로×0.95×창 비율), 남는 공간을 비율대로 채움(`TripModeView.windowWidthFor`, 최대 폭 제한 없음) | trip_mode_view.dart, trip_window.dart |

**Trip 모드에는 목표·FINISH 2줄이 없다** (v1.16.0 사용자 지시 "trip 모드는 목표, finish 2라인 제거", 다른 모드는 유지 — 사용자 선택). main이 `TopBar(showGoalBars: 모드 != trip)`을 넘기고, TopBar 높이에서 그 줄을 빼므로 비운 만큼 창문 액자가 위로 커진다. 컨트롤 아이콘은 모든 모드에서 왼쪽 세로 줄(`flow-top-bar`의 '화면 배치')이고, 창문은 그 오른쪽 남는 공간을 채운다(겹치지 않음).

main.dart에서 trip은 `switch` 앞에서 `TripModeView`로 먼저 돌려준다(switch의 `case DisplayMode.trip`은 normal과 같이 묶어 둔 자리 채우기).

## 타이머·Daily·마지막 위치 규칙 모음 (2026-12-24 능력 평가 뒤 한 곳에 모음, 맡은 팀 T2 타이머 · T1 스케줄)
흩어져 있던 규칙의 빠른 표. 자세한 이유·역사는 오른쪽 칸의 원래 절을 연다. 값은 코드 기준(2026-12-24 다시 셈).
| 규칙 | 값·동작 | 코드 근거 | 원래 절 |
|---|---|---|---|
| slim 화면 | 타이머 시작 **60초 뒤**, 재생 중일 때만(그 전엔 normal). 시작 초는 모드를 slim으로 바꿀 때 기억 | `main.dart:1123`, `:562` | 위 모드 표 |
| 리셋 | 남은 시간 처음으로 + 멈춤 + 영상(PC 배경·Trip)도 0초, 물 표시 0 | `main.dart:539-543` `_resetTimer` | 아래 '영상은 타이머를 따른다'(v1.14.10) |
| 재생·멈춤 ↔ 영상 | ▶ = 영상 재생, ⏸·시간 끝 = 그 자리 멈춤 | `main.dart:533` `_syncBgVideoPlaying` | 같은 줄 |
| 재생 중 어둡게 | 하단 버튼·접기·전체 화면 버튼 **21%**(0.35 → v1.16.7 0.21), 0.3초, 마우스 올리면 1.0, 재생 버튼 안 물은 안 어둡게 | `dim_when_playing.dart:34` | `flow-top-bar` '재생하면 접고 어둡게' |
| Daily 박스 재생 중 | 바탕 12%·글자 80% | `daily_schedule_box.dart:25,28` | `flow-top-bar` 'Daily 박스도 재생 중 어둡게' |
| Daily `:` 깜빡임 | 짝수 초 보임·홀수 초 투명, 타이머 따로 없음(main 1초 `_currentTime`) | `daily_schedule_box.dart:8`, `main.dart` `_startClockTimer` | `flow-top-bar` 'Daily 시계' |
| 리스트 마지막 위치 | 선택은 `_select`로만, `문서/FlowSettings/list_positions.json` 최근 200개, 다시 열면 선택 + 위에서 30% 스크롤(순서는 안 바꿈) | `list_position_service.dart:10-14`, `list_sidebar.dart:614` | `flow-list-sidebars` `references/사이드바-화면규격.md` '마지막 선택 위치' |
- 이 표의 값을 바꾸면 원래 절과 이 표를 함께 고친다(한쪽만 고치면 평가에서 틀림).

## Trip 창문 규격 (v1.14.5: 사용자 사진에서 잘라 낸 PNG 액자)
- **사용자 지적 (2026-12-07)**: "첨부한 액자 형태만 이미지를 캡처해서 사용하면 되지 않나? 첨부 이미지와 너무 차이가 심하다."
  - 원인: v1.14.0~1.14.4에서 액자를 코드(그라데이션 여러 겹)와 Figma로 흉내 냈다. 사진의 조명과 질감은 이 방식으로 맞출 수 없었다.
  - 규칙: **사진과 똑같이 만들어야 하는 요청이면 사진을 직접 잘라 쓰는 방법을 첫 계획에 올린다.** 사용자에게 원본 파일(클수록 좋음)을 받는다. 채팅에 붙인 이미지는 줄어든 크기로만 남을 수 있다(첫 사진 517×625는 파일로 남지 않았고, 306×377만 남았다).
- **만드는 법 (v1.16.12부터)**: `python tools/trip_frame/make_frame.py tools/trip_frame/airframe.png assets/images/trip_window_frame.png` (원본 = 사용자 파일 `image/airframe.png`의 사본. 예전 v1.16.11까지는 reference.png로 만들었다)
  - 원본 `reference.png`는 717×851, 사용자가 보낸 사진이다.
  - 유리 구멍을 투명하게 뚫는다. 좌 103, 우 581, 위 107(블라인드 아래 끝에서 자름), 아래 766이다.
  - 위 곡선은 반지름 320(y 290까지), 아래 곡선은 반지름 215(y 551부터)다. 잔상을 막으려고 구멍을 3px 넓히고 0.8px 흐리게 한다.
  - **바깥은 둥글게 투명 페이드**다(v1.14.6 사용자 지시 "사각형 모서리부 라운드 그라데이션, 사각형이 보인다").
    - 둥근 사각형 마스크(가로 3.5%·세로 2% 안쪽, 모서리 짧은 변×0.45)를 짧은 변×0.06으로 흐린다.
    - 여기에 이미지 끝 띠(짧은 변×0.06)에서 0 → 1로 오르는 경사를 곱한다. 이렇게 해야 **끝의 투명도가 0**이 된다.
    - 흐린 마스크만 쓰면 끝이 0이 안 돼 흐린 사각형이 보였다. 확인 방법: 테두리 픽셀 알파의 최댓값이 0인지 본다.
    - 예전(v1.14.5)에는 RGB만 검정으로 어둡게 해서, 사각형 경계와 갈색 모서리가 보였다.
  - 구멍 수치는 사진 위에 윤곽선을 그려(`overlay`) 눈으로 맞췄다. 행마다 밝기 경계를 찾는 방법은 아래쪽이 구름 때문에 흔들려서 위·좌·우 기준을 잡는 데만 썼다.
  - 파란 배경에 합성해 사진 하늘이 남지 않았는지 확인한다. 아래 모서리에 구름 잔상이 있어서 반지름을 230 → 215로 줄였다.
- **앱**: `TripWindow`는 Stack이다.
  - ① `ClipPath(_GlassClipper)`로 자른 영상(없으면 노을 하늘 `skyColors`).
  - ② `Image.asset(frameAsset, fit: fill)`을 맨 위에 둔다(IgnorePointer).
  - ~~위 모서리 둥글기 `topFillet = 45`(v1.16.10)~~ → v1.16.11에서 없앰(아래 '사진 그대로'). 위쪽은 사진 모양 그대로 따른다.
- 구멍 수치는 `TripWindow.glass*`·`topRadius`·`bottomRadius`·`topFillet` 상수로 두며, **make_frame.py와 같아야 한다**. 하나를 바꾸면 둘 다 바꾸고, 테스트(`trip_mode_test`의 `glassPath`)를 돌린다.
- 비율 = 717/851. 폭은 TripModeView가 정한다(위 표).
- 예전 Figma 디자인(v1.14.4): https://www.figma.com/design/0YExMqr0Zn4A9BzdV6QgMb. 지금은 쓰지 않는다.
- **앱 배경 = 완전 검정 `BackgroundEngine.appBackgroundColor`(#000000), 모든 모드**(v1.14.4 사용자 선택). v1.14.2의 'Trip 배경 = 벽 색 #2B2620'은 없앴다. 버튼 색은 테마 색 그대로다.
- 유리 안: 여행배경 영상 목록 `TripWindow(videoPaths:)`을 `BoxFit.cover`, **소리 없이 차례로 이어서**(v1.17.0): 1개면 `setLooping(true)`, 여러 개면 looping 끄고 `_onTick` 리스너가 끝(`isCompleted` 또는 멈춤+position≥duration)을 보면 `_index+1`(마지막이면 0)로 `_load()`. 없는·못 여는 파일은 건너뛰고 한 바퀴 돌면 멈춤(하늘). 늦게 끝난 예전 불러오기는 `_loadSerial`로 버린다. 목록이 바뀌면(`listEquals`) 0번부터, reloadToken은 지금 영상 위치부터, restartToken은 지금 영상 0초. 영상이 없으면 하늘 그라데이션(`0xFFB9C6CC → 0xFFF0C6A0`).
- 수치는 모두 `TripWindow`의 이름 붙은 상수다.
- **영상은 타이머를 따른다 (v1.14.10, Trip 창문 영상 + PC 배경 영상 모두)**: ▶(타이머 재생) = 영상 재생, ⏸·시간 끝 = 그 자리에서 멈춤, 앱을 막 켰을 때도 멈춘 첫 화면, **하단 리셋 = 영상도 0초로 + 멈춤**.
  - PC 배경: main.dart `initState`에서 `_isRunningNotifier.addListener(_syncBgVideoPlaying)`. `_updateBackground`는 `_isRunningNotifier.value`일 때만 play. `_resetTimer`가 `_videoPlayerController?.seekTo(Duration.zero)`.
  - Trip: `TripModeView`/`TripWindow`의 `playing`(= isRunning)과 `restartToken`(main `_videoRestartToken`, `_resetTimer`에서 ++). `didUpdateWidget`에서 playing이 바뀌면 play/pause, 토큰이 바뀌면 seekTo(0). `_load`도 playing일 때만 play(모니터 이동 뒤 다시 만들 때 포함).
  - 버튼마다 영상 명령을 넣지 않고 notifier 하나를 듣는다 → 시간이 끝나 저절로 멈출 때도 같이 멈춘다.
- 다른 모니터로 옮기면 영상이 멈추는 문제 때문에 `reloadToken`이 바뀌면 재생기를 새로 만들어 보던 위치부터 잇는다(`flow-window`의 '멀티 모니터' 절).
- 영상 재생기는 **TripWindow가 직접 만들고 dispose**한다. main.dart의 PC배경 재생기와는 따로 있고, Trip 모드가 아니면 재생하지 않는다(실행 속도). 경로가 바뀌면 `didUpdateWidget`에서 다시 불러온다.

## URL 영상 시험 (별도 앱, 2026-12-09)
- 사용자 지시 "원하는 영상 URL을 창 모양으로 재생하는 작업 별도 앱 프로젝트로 테스트" → `../trip_url_test` (WebView2 `webview_windows`, 창문 모양 ClipPath + 액자 PNG). 시험 결과는 그 프로젝트의 `.claude/skills/trip-url-test/SKILL.md`. **v1.18.0에서 Flow에 넣었다(아래 'URL 모드'). 새 기능은 시험 앱에서 먼저 시험한 뒤 `lib/client/trip_url/`로 옮긴다.**

## URL 모드 (v1.18.0, 2026-12-09 사용자 지시 "설정에 영상설정 URL·파일 모드 2개, 선택해서 사용, 코드 완전 독립, url 링크 추가 창에 위→아래로 적으면 순서대로 연속 재생")
- **코드 독립**: `lib/client/trip_url/` — `lib/engine/trip_url_scripts.dart`(`TripUrlScripts`: 주소 해석 `resolve`, 가림 `coverScript`, 광고 `autoSkipScript`·`skipClick`, `zoomScript`, `soundScript`, 연속 재생 `loopScript`·`pauseScript`·`stateScript`, `parseLines`), `trip_url_window.dart`(`TripUrlWindow`), `glass_dock.dart`(유리 버튼 묶음), `url_list_dialog.dart`('URL 링크 추가' 창 + 로그인 창). 파일 재생(`TripWindow`, video_player)은 건드리지 않고, 액자 그림·유리 경로(`TripWindow.frameAsset`·`glassPath`·`aspectRatio`·하늘 색)만 가져다 쓴다. 시험 앱 코드에서 옮김(`VideoUrl` → `TripUrlScripts`).
- 연결: `TripModeView(urls:)`가 비어 있지 않으면 `TripUrlWindow`, 아니면 `TripWindow`. main은 `_tripBackground.useUrl ? urls : []`를 넘긴다. onApply 인자는 그대로(`newTrip`).
- 값: `TripBackground`에 `mode`(`TripSource.file|url`)·`urls` 추가, `copyWith`. `useUrl` = URL 모드이고 주소가 있을 때. 저장 JSON에 `"mode":"file|url"`, `"urls":[...]` 추가(없으면 파일 모드·빈 목록 → 예전 파일 그대로 읽힘). label: URL 모드면 `첫 주소 외 N개`.
- 설정 칸: 제목 아래 줄 `[파일 모드](key tripModeFile) [URL 모드](tripModeUrl)` ChoiceChip + `배경`(v1.21.0 전 이름 '여행배경 반영', key tripApplyButton, `SettingsDialog.tripApplyLabel`) → 다음 줄 파일 모드면 `파일`·`폴더`, URL 모드면 `URL`(key tripUrlButton, add_link) → 지우기(지금 모드 목록만) → `✈ label`. 파일·폴더를 고르면 파일 모드, URL 창에서 확인하면 URL 모드로 바뀐다. 두 목록은 따로 기억.
- 'URL 링크 추가' 창(`UrlListDialog.show`): 여러 줄 입력(key tripUrlText), 한 줄에 주소 하나, 빈 줄·`#` 줄 건너뜀, `주소 N개`(tripUrlCount), `유튜브 로그인`(tripUrlLogin: 큰 창에 Google 로그인 → youtube, Flow의 WebView2 저장 폴더에 남음 — 시험 앱과 따로라 Flow에서 처음 한 번 로그인), 취소/확인(tripUrlOk).
- 재생(`TripUrlWindow`): 주소마다 `loadUrl`(영상 파일 주소는 video 한 장 HTML) → 열리면 loop(주소 1개면 true)·pause(타이머 정지면 true)·자동 건너뛰기·가림·확대·소리 스크립트. 1초마다 `stateScript` → `AD`면 AD 밝게, `END`(영상 `ended` 이벤트, 광고 아님)면 다음 주소(마지막 뒤 0번). `playing`이 바뀌면 `pauseScript`. 웹 화면은 `IgnorePointer`, 액자 그림이 눌림을 받아 Trip 카운트가 그대로 오른다. WebView2를 못 열면 하늘 그라데이션.
- 유리 버튼 묶음은 URL 모드에만(사용자 선택). **위치·펼침 = 원호 (v1.18.3 사용자 시안 ② "접는 아이콘 좌하로, 펼치는 것은 좌하 기준 타원 형태로 위·아래" + "펼친 바 위치를 첨부 표시부로")**: `GlassDock(area, arc: DockArc(center, closedRadius/Angle, openRadius/Angle))`. 값은 사용자 캡처(액자 376px)에서 잰 액자 폭 대비 상수 `TripUrlWindow.dockArcCenterX/Y 0.529/0.771`(오른쪽 아래 곡선 홈의 원 중심), 접힘 `dockClosedRadius 0.388 · 40°`(화살표 1 끝 = 홈), 펼침 `dockOpenRadius 0.515 · 36°`(사용자가 빨갛게 표시한 액자 바깥 오른쪽 아래). 펼침: 캡슐 길이(easeOutBack)·반지름·각도(easeInOut)가 함께 바뀌어 **가운데에서 위·아래로** 늘어나며 바깥으로 옮겨 가고, 위→아래 AD · 소리 · − · +(칸 간격 = 지름×1.12 ÷ 반지름 라디안). 흰 물방울·AD도 가운데에서 제 칸으로 퍼진다. 캡슐 = 바깥 호 + 끝 반원 + 안쪽 호 + 시작 반원(`Path.arcTo` 4번), 반사광 = 안쪽 가장자리에서 지름×0.22 띄운 호(굵기 0.12, 흐림).
  - **액자 밖으로 펼친 바도 눌리게 = 창 안 `_HitBeyondStack`** (v1.18.5): TripUrlWindow 맨 바깥을 `Stack` 하위 클래스로 바꿔 `RenderStack.hitTest`에서 자기 크기 검사를 빼고 자식에게 넘긴다. 창문(`SizedBox w×h`)이 크기를 정하고, 묶음은 `Positioned(0,0)` + `GlassDock(area = 액자 × dockAreaScale 1.3)`. 액자 누름(Trip 카운트)은 TripModeView 바깥 GestureDetector 대신 **TripUrlWindow(onTap:)의 액자 그림 GestureDetector**가 받는다(바깥 GestureDetector·SizedBox는 크기 밖 누름을 버림). 부모(Center·Opacity)는 화면 전체라 위치를 그대로 넘긴다. 영역이 넓어도 캡슐 밖은 통과: `MouseRegion(hitTestBehavior: deferToChild)` + 캡슐 `CustomPainter.hitTest = path.contains`(기본 true라 다 막음). 테스트 '펼친 AD가 액자 밖에 있어도 눌리고, 액자를 누르면 카운트'.
  - **⚠ 위층(OverlayPortal)에 그리지 않는다** (v1.18.3에 썼다가 사용자 지적 v1.18.4 "집중모드 상태에서 url 설정의 AD 버튼이 보이고 동작한다" + 앱 캡처에서 끝장 리스트 위에도 AD가 보임): Overlay는 같은 화면의 사이드바·집중모드(FocusModeScreen)보다 위에 그려진다. 지금은 창 안에 있어 사이드바·집중모드 아래에 깔린다. 그래도 집중모드 중에는 `TripModeView(showDock: !_focusModeActive)` → `TripUrlWindow(showDock: false)`로 묶음을 빼서 눌리지도 않게 한다(테스트 '집중모드 중(showDock false)에는 AD 유리 버튼이 없다' — TripUrlWindow는 테스트에서 WebView 초기화가 조용히 실패해도 그려진다). **화면 위에 겹치는 것을 새로 넣으면 사이드바·집중모드·다이얼로그를 연 상태로 한 번씩 캡처해 본다.**
  - 장면 확인: 임시 테스트로 `matchesGoldenFile --update-goldens` 0·100·200·300·400·700ms를 찍어 한 줄로 이어 본다(끝나면 임시 폴더 삭제 — 셸 현재 폴더가 그 안이면 삭제 실패하니 밖에서).
  - (이전 v1.18.2: 오른쪽 테두리 곧은 구간 홈 0.90·높이 0.70, 위로만 펼침.) **설명 글 없음(v1.18.2 사용자 지시 "설명 텍스트 제거")**: Tooltip 대신 `Semantics(label)`만(디자인 원칙 6번 툴팁 필수의 예외), 테스트가 Tooltip 없음을 검사. 지름 = `GlassDock.sizeFor` (= ControlColumn.iconSizeFor). `glass_dock.dart`는 v1.18.2까지 시험 앱과 같은 파일이었다 — v1.18.3 원호판은 Flow만(시험 앱 trip_url_test는 예전 세로판, 맞추려면 `cp` 후 main.dart에 area·arc 넣기).
- **v1.18.1 (사용자 그림 "펼칠 때 테두리 타원형" + "AD 지금보다 70% 어둡게, 마우스 올리면 밝게" + 참고 영상 초당 15장 재확인)**: 펼치면 AD 원이 위로 늘어나 **AD까지 감싼 캡슐 하나**(높이 = 지름 + 칸 수 × 지름 × 1.12). 펼침 620ms·접힘 420ms, t 구간: 0~0.5 캡슐 늘어남(easeOutBack, 살짝 넘침 — 넘친 부분이 잘리지 않게 바깥은 `Stack(clipBehavior: none)` + `Positioned(height: h)`; `Align`+`SizedBox`로 두면 부모 높이에 막혀 넘침이 안 보였다) / 0.08~0.68 흰 원들이 AD 가운데에서 칸 자리로 퍼짐(easeInOutCubic) — **gooey**: 흰 원을 `ImageFiltered(blur σ=지름×0.14)` 뒤 `ColorFilter.matrix` 알파 ×18 −7×255로 잘라, 가까우면 붙고 멀어지면 잘록해지다 끊어진다 / 0.66~1 흰 원이 줄며 아이콘. 접기는 reverse. 밝기: `MouseRegion` hover면 1, 아니면 `dimOpacity 0.3`(200ms), anchor가 bright(광고 중)이면 늘 1(상태 표시는 흐리게 하지 않음).
- 움직임 확인: 임시 테스트에서 48ms마다 `matchesGoldenFile --update-goldens`로 PNG를 뽑아 한 장으로 이어 보고 지운다(시험 앱 skill 참고).
- **v1.21.0 (2026-12-31 사용자 버전관리 [수정사항] 3줄)**:
  - URL 창 '확인' = 바로 적용·저장: `_editTripUrls`가 `_appliedTrip.copyWith(mode: url, urls:)`로 `onApply(newTrip:)`(→ main이 `TripBackgroundSettings.save`). **원인**: 예전엔 설정 칸 `_trip`만 바꾸고 '여행배경 반영'을 따로 눌러야 저장돼, 확인 후 설정을 닫으면 목록이 사라졌다(순서를 바꿔도 예전 순서로 재생된 것도 같은 원인 — 적용이 안 됨). 아직 반영 안 한 파일 목록은 섞지 않는다(`_applyLook`과 같은 방식).
  - 재생은 **늘 목록 첫 줄부터**: `TripUrlWindow.firstIndex = 0` — 앱 켤 때·목록 바뀜(`listEquals`)·`restartToken` 바뀜 때 `_restart()`. 마지막 재생 위치는 기억·저장하지 않는다.
  - `배경` 버튼(`_applyTrip`): 목록 적용 + URL 모드면 `onRestartTrip` → main `_tripUrlRestartToken++` → `TripModeView(urlRestartToken:)` → `TripUrlWindow(restartToken:)` → 지금 것을 pauseScript로 멈추고 첫 주소를 다시 연다(같은 주소여도 새로 불러와 처음부터). 재생·멈춤은 불러온 뒤 타이머를 따른다(v1.14.10 규칙). 파일 모드는 예전 그대로(restart 안 부름). 파일 영상의 `restartToken`(리셋)과는 따로다 — 리셋은 URL을 건드리지 않는다.
- 테스트 `test/trip_url_test.dart`: parseLines, resolve, 스크립트 내용, 저장·예전 형식, 설정 모드 전환 → URL 창 → 반영 값(파일 목록 유지), 유리 묶음 펼치기·접기. WebView2 화면 자체는 테스트에서 띄우지 않는다.

## 설정 '여행배경' (settings_dialog.dart)
- PC 배경 칸 바로 아래 `TripView 영상 (Trip 모드 창문 안)` 칸 (v1.17.0 사용자 지시 "폴더만 설정하면 폴더 안의 모든 동영상을 연속해서, 파일 선택이면 선택한 파일만 연속해서"): `파일` 버튼(key `tripBgButton`, 비행기 아이콘, **여러 개 선택**) → `폴더` 버튼(key `tripFolderButton`, `getDirectoryPath`) → 휴지통(설정 있을 때) → `배경`(v1.21.0 전 '여행배경 반영'). 아래에 `✈ ${label}`(key `tripLabel`: `폴더: 이름` / `a.mp4` / `a.mp4 외 N개`).
- 값 = `TripBackground(folder, files)` (`lib/engine/trip_background_settings.dart`). 폴더가 있으면 `playlist()` = 폴더 바로 안 영상(mp4·mov·avi·wmv·mkv, 대소문자 무시) **이름순**, 하위 폴더 제외, 부를 때마다 다시 읽음. 아니면 files를 고른 순서대로. 정할 것 기본값(사용자에게 알림): 이름순, 끝나면 처음으로, 하위 폴더 제외.
- 영상이 커서 **복사하지 않고 원래 경로**를 쓴다(1.16.x까지 한 파일은 `bg_media`에 복사했음 — 그 경로는 그대로 읽힌다).
- 반영하면 `onApply(newTrip:)` → main이 `_tripBackground`·`_tripPlaylist = newTrip.playlist()`를 바꾸고 `TripBackgroundSettings.save`. 앱 시작 때 load 후 같은 방식으로 목록을 만든다.
- 저장 파일: 문서 폴더 `FlowSettings/trip_background.json` `{"folder": "...", "files": [...]}`. 예전 `{"videoPath": "..."}`는 파일 1개로 읽는다(쓰기는 새 형식만). 없거나 깨졌으면 빈 값.
- 테스트(trip_mode_test): 저장·불러오기·예전 형식, 폴더 이름순·제외 규칙, 설정 버튼·label·반영 값, 없는 영상만 있으면 건너뛰다 하늘.
- PC배경 경로(`_bgVideoPath`)는 지금도 저장하지 않는다(예전 그대로).
- `onApply`에 이름 붙은 인자를 추가하면 **테스트의 onApply 클로저(focus_mode_test.dart 등)에도 같은 인자를 넣어야** 컴파일된다.

## 모든 모드 공통 크기 (2026-12-07 사용자 지시, v1.14.1)
- **상부 표시부 2/3**: 목표·FINISH, Daily 박스를 포함한 TopBar 전체를(v1.16.0부터 아이콘은 TopBar 밖 ControlColumn, 같은 2/3 크기) `ScaledArea`(lib/client/scaled_area.dart)로 `TopBar.displayScale = 2/3` 배율로 줄여 그린다. TopBar 안의 배치·상수·테스트는 그대로 둔다.
  - main.dart가 TopBar에 `maxWidth: 화면폭 / displayScale`을 넘긴다. 그래야 줄인 뒤 화면 폭을 꽉 채운다.
  - v1.16.0부터 본문은 Column 안에서 ScaledArea 바로 아래에 온다(본문 위 여백 SizedBox 없음).
  - ScaledArea는 `SizedBox(폭, 높이×scale) > OverflowBox(폭/scale, 높이) > Transform.scale(topLeft)` 순서다. **OverflowBox가 Transform 바깥**이어야 오른쪽 아이콘(설정 등)이 눌린다. 안쪽에 두면 OverflowBox 크기 검사에 걸려 오른쪽 1/3이 안 눌린다.
- **하단 아이콘 1/2**: `SetGroup.sizeScale = 0.5`를 버튼 크기, 컨테이너 높이, 사이 간격에 곱한다.
- **버튼 = 반투명 유리(글래스) 효과** (v1.14.2, 모든 모드·모든 ClayButton): 버튼 색(평소 알파 220/255, 누르면 1.0) 위에 아래 효과를 넣는다. 수치는 모두 `_ClayButtonState`의 `glass*` 상수다.
  - 위→아래 그라데이션: 흰색 0.30(누르면 0.15) → 0.08 → 0을 `Color.alphaBlend`로 섞는다.
  - 흰 테두리: 알파 0.35, 두께 1.
  - 그림자: 검정 0.30, 아래로 3, 흐림 8. 누르면 없앤다.
  - 변경 이력: v1.14.1에서 "글레스적용 빼기"로 예전 클레이 번짐(하얀 번짐 그림자)을 없앴다. 그 뒤 사용자가 "모든 아이콘에 버튼 글래스 효과 추가"를 요청해 반투명 유리로 다시 넣었다. 예전 하얀 번짐은 쓰지 않는다.
  - 배경색과 같은 색 버튼(TRIP 모드 버튼, 격자 아이콘)도 유리 하이라이트 덕분에 모양이 보인다.
- **재생 버튼 = 예전 유리 버튼 + 물 채우기만 (v1.14.8, 모든 모드)**: SetGroup 가운데 버튼은 `WaterFillButton`(lib/client/water_fill_button.dart, StatelessWidget)이다.
  - 구조: Stack[ 예전 `ClayButton`(아이콘 없이, 색·유리 효과·누름 그대로) → IgnorePointer(테두리 1px 안쪽 ClipOval > 아래 정렬 FractionallySizedBox(heightFactor = progress), 물 색 알파 0.85 + 흰 수면선) → IgnorePointer(예전 아이콘 play_circle/pause_circle, theme.textColor, 지름×0.45) ].
  - main.dart가 `progress = (_maxSeconds - 남은 초) / _maxSeconds`(0~1)를 SetGroup에 넘긴다. 시작 전·리셋 = 0(물 없음), 일시정지 = 그 높이 유지, 끝 = 가득.
  - **원 안 배경색은 재생 중에도 바꾸지 않는다** = 항상 `theme.primaryColor.withAlpha(90)`. 바뀌는 건 차오르는 물 색과 ▶/⏸ 아이콘뿐(v1.14.9 사용자 지적 "왜 원 안 컬러를 수정했지?"). 원인: 예전 SetGroup의 `isRunning ? accentColor : primaryColor`를 "전의 버튼 복원"으로 그대로 옮겼다. **예전 코드를 되살릴 때 새 기능과 겹치는 옛 동작(재생 중 색 바꾸기 등)은 빼야 하는지 먼저 따진다.**
  - 색 `WaterFillButton.colorAt(p)` = 초록 #22C55E → 노랑 #EAB308 → 빨강 #EF4444.
  - **바깥 원형 진행 링(시계 카운터)·기포는 넣지 않는다** (v1.14.7 C안에 있던 것, v1.14.8 사용자 지시 "외곽 원형 시계 카운터 제외, 링 디자인도 제거해서 전의 버튼으로 복원하고 채우는 것만"). 애니메이션 컨트롤러 없음.
  - **Trip 모드만 재생 버튼 1.5배**: `SetGroup.playScale`에 `SetGroup.tripPlayScale = 1.5`(다른 모드 1). 컨테이너 높이가 재생 버튼보다 작으면 버튼 크기로 늘린다(FittedBox로 줄어들지 않게). 리셋·사운드는 그대로.
  - 시안을 먼저 보여 줄 때: Design 캔버스 artifact에 움직이는 3안을 나란히 두고(데모 10/20/60초), 사용자가 고른 뒤 앱에 넣는다(2026-12-07 시안 페이지 https://claude.ai/artifact/7vHNriGaRBQxBiX8RAZQoi). **시안에 덧붙인 장식(링·기포)은 사용자가 원치 않을 수 있다** — 요청 핵심(물 채우기)만 넣고 장식은 따로 물어보는 편이 낫다.
- 테스트에서 빈 `SizedBox`를 누르려면 GestureDetector에 `behavior: HitTestBehavior.opaque`를 줘야 한다(안 주면 눌리지 않아 테스트가 잘못 실패함).

## 테스트
`test/trip_mode_test.dart`에서 확인하는 것: 모드 마지막이 trip인지, 창문이 보이고 원(touch_app)이 없는지, 창문을 누르면 카운트되는지, 비율·확장자, 저장/불러오기, 설정 버튼과 반영.
`test/water_fill_button_test.dart`: 물 색 3단계, 재생 버튼이 WaterFillButton이고 누르면 onToggle, 재생 중 pause_circle·CustomPaint(링) 없음·물 층 있음, Trip 배율 1.5배.

## 사용자 요청 기록
- 2026-12-07: "Trip 모드 추가, Slim 모드의 원과 카운터 자리에 첨부 사진 같은 비행기 창, 설정에 TripView 영상 '여행배경' 버튼(PC배경과 같은 구조), 불러온 동영상을 창문 안에 보여줌" → v1.14.0. 하단 버튼·문구는 Slim과 똑같이 유지(사용자 선택).
- 2026-12-07 (2차, 사용자가 화면 캡처에 빨간 표시): "click to count, 창문 아이콘 2개 제거, 상부 표시부 2/3, 하단 아이콘 1/2, 창문 비율대로 크게" + 질문 답 "모든 모드에 적용, 글레스적용 빼기(=버튼 유리·빛 효과)" → v1.14.1.
- 2026-12-07 (3차): "창문 옆 컬러를 trip 배경으로, 모든 모드 모든 아이콘에 버튼 글래스 효과" + 질문 답 "반투명 유리, Trip에서만" → v1.14.2. 사용자 표기 '클레스·글레스' = 글래스(유리).
- 2026-12-07 (5차): "trip 액자를 피그마에서 디자인하고 첨부 사진처럼 그라데이션, 배경 완전 블랙" + 질문 답 "Figma 후 앱 적용, 검정은 모든 모드" → v1.14.4.
- 2026-12-07 (6차): "액자 이미지를 캡처해 쓰면 되지 않나, 차이가 심하다" → 원본 사진 717×851을 받아 PNG 액자로 바꿈 → v1.14.5.
- 2026-12-07 (7차): "사각형 모서리 라운드 그라데이션, trip을 모드 1번으로" + 질문 답 "Trip으로 시작" → v1.14.6.
- 2026-12-07 (8차, 사용자가 재생 버튼 안에 빨간 가로줄 그림): "trip에서 플레이를 누르면 설정 시간 카운터 시작, 플레이 버튼이 물이 차오르듯 색이 바뀌며 차오름, 시안 3개" → 움직이는 시안 페이지(A 물결/B 노을/C 빛 링+기포). 이어서 "C안 적용, 아이콘 1.5배" + 질문 답 "Trip 재생 버튼만 1.5배, C안은 모든 모드, 캡처 확인 생략" → v1.14.7.
- 2026-12-07 (9차): "플레이 버튼 외곽 원형 시계 카운터 제외" + 질문 답 "링 디자인도 제거해서 전의 버튼으로 복원하고 채우는 것만 적용" → v1.14.8 (기포도 뺌).
- 2026-12-07 (10차): "플레이 시 원 안 배경 컬러는 그대로, 채우는 컬러만 차오르는 구조인데 왜 원 안 컬러를 수정했지?" → 재생 중 accentColor 전환 제거 → v1.14.9.
- 2026-12-07 (11차): "하단 리셋을 누르면 실행 중인 영상도 처음 위치로, 플레이 버튼이 동작하면 영상도 동작, 정지하면 정지" + 질문 답 "Trip+PC 배경 둘 다, 멈춰 있을 땐 멈춘 화면" → v1.14.10.
- 2026-12-07 (12차, 화면 캡처에 빨간 표시): "trip 모드는 목표·finish 2라인 제거, 상단 아이콘 수평열을 수직으로, 컨트롤 라인 아이콘은 항상 위에, 영상 액자를 위로 늘려라" + 질문 답 "컨트롤 = 메인화면 위쪽 1번째(겹침 X), 아이콘은 왼쪽 세로 줄·모든 모드, 목표·FINISH 제거는 Trip만, Daily 박스 유무 오토레이아웃" → v1.16.0.
- 2026-12-07 (13차, 화면 캡처에 빨간 표시): "세로 아이콘을 지정된 모바일 사이즈에 배치(좌측 끝 X), 아이콘 모두 같은 원형, 액자 우측을 좌측과 대칭, 플레이 버튼·액자 중앙 = 화면 정중앙" + 질문 답 "모바일 = 세로 9:16, 모드 버튼 아이콘만·이름은 툴팁, 먼저 캔바에 디자인해 보여주고 확인 후 처리" → 시안 https://canva.link/8uz7n7qlndvoqc1 → 사용자 답 "아이콘은 기존 아이콘 유지·같은 원형, 액자 위·아래로 더 늘려라(선택: 세로로만), **실제 이미지는 현재 액자 이미지, 캔바 액자는 시안일 뿐 같은 디자인으로 하면 안 된다**" → v1.16.1.
  - **시안의 그림(글자 아이콘, 직접 그린 유리 모양·하늘)은 배치만 보여 주는 것이다. 앱에는 지금 쓰는 아이콘·액자 PNG를 그대로 쓴다.** 시안을 보여 줄 때 "아이콘 글자·유리색은 자리 표시"라고 미리 말한다.
- **모바일 영역 (v1.16.1, 모든 모드)**: main.dart `SafeArea > Center > SizedBox(폭 = _mobileAreaWidth = min(높이×9/16, 창 폭)) > Stack[ Positioned.fill(LayoutBuilder > Column[ Padding(left: colW, ScaledArea(TopBar)), Expanded(Padding(좌우 colW, 모드 화면)), SetGroup, 여백 ]), Positioned(top 0, left 0, bottom 0, ControlColumn) ]`. colW = `ControlColumn.outerWidthFor(iconSizeFor(screen))`. 본문 좌우 여백이 같아서 **액자·재생 버튼 가운데 = 화면 정중앙**, Daily·목표 바는 아이콘 바로 옆~영역 오른쪽 끝.
- ~~액자 좌우 대칭(v1.16.1, 왼쪽 절반 거울)~~ → v1.16.11에서 없앰.
- **액자 = 사진 그대로 (v1.16.11, 사용자 첨부 사진 = `reference.png`와 픽셀까지 같음, 선택 "②사진 그대로" + "모서리 4개 라운드 그라데이션")**: 시안 ①지금 / ②사진 그대로 / ③사진 그대로+대칭을 요트 화면을 넣어 비교 → ②.
  - `make_frame.py`(numpy·scipy 사용): ① 거울 없이 폭만 L+R=684로 자름(유리 가운데 342 = 이미지 가운데 → 화면 정중앙 유지, 오른쪽 벽 33px만 잘림) ② 구멍 옆·아래는 수식 곡선, **위는 사진의 블라인드 아래 끝을 열마다 찾아 따라감**(y 95~125에서 밝기가 18 넘게 오르는 곳 + 2px, 15px 평균; 결과 103~110px, 사진이 살짝 기울어 있음). 블라인드 끝의 밝은 선은 액자에 남는다 ③ **입체감 = 사진 유리 가장자리 그늘을 반투명 검정으로 남김**(그 줄 하늘 밝기(가장자리 60px 안 80백분위)보다 어두운 만큼 ×1.3, 최대 0.85, 가장자리 50px 띠) ④ 바깥은 사진 벽을 보이게 두고 **둥근 사각형(라운드 짧은 변×0.14, 흐림 ×0.02) + 끝 띠(×0.03)로 네 모서리를 둥글게 투명 처리**.
  - Dart `TripWindow.glassTop = 100`: 영상은 PNG 구멍보다 조금 위에서 자르고 블라인드는 PNG가 덮는다(`topFillet` 없음). 테스트 '영상 자르는 모양은 액자 PNG 구멍(투명)을 모두 덮는다'(유리 근처에서 알파<20인 점이 모두 glassPath 안; glassTop=115로 바꾸면 77점이 드러나 실패하는 것 확인).
  - 확인: 검정 배경에 영상 대신 사진(요트 캡처)을 넣고 PNG를 얹어 본다.
- **액자 = 사용자 파일 airframe.png 그대로 (v1.16.12, 사용자 지시 "image/airframe.png 파일 그대로 적용")**: 사용자가 reference.png를 키우고 바깥을 둥근 창 모양으로 오려 낸 파일(753x916, 바깥 투명). 회색조 차이 최소로 맞춰 보니 **airframe(x,y) = reference(x/1.078, (y+1)/1.078)**(오차 MSE 1.8).
  - make_frame.py: 파일 픽셀·바깥 알파를 그대로 쓰고(바깥 흐림 없음), 유리만 뚫는다. 유리 수치는 예전 reference 값 × `S=1.078` (+ `SHIFT_Y=-1`). 그늘(입체감)은 v1.16.11과 같은 방법. 왼쪽에 투명 `PAD_LEFT=16` → 769x916, 유리 가운데 384.7 = 이미지 가운데 384.5(화면 정중앙).
  - **위쪽은 블라인드 끝을 따라 자르지 않는다** (사용자 지시 "'위쪽은 블라인드 끝을 따라 자르고' 하지 말 것"): 블라인드 아래 곧은 선 `TOP0 = 110`(사진 블라인드 끝 103~110 중 가장 아래)으로 자르고, 파일의 블라인드·테두리 픽셀은 건드리지 않는다.
  - Dart `TripWindow`: `srcScale 1.078, padX 16, shiftY -1`, `imageWidth 769 × imageHeight 916`, 유리 상수 = reference 값 × srcScale + padX/shiftY (`glassTop = 104 × srcScale + shiftY`, PNG 구멍보다 조금 위). 테스트 '영상 자르는 모양은 액자 PNG 구멍(투명)을 모두 덮는다'가 그대로 지켜 준다.
  - **위 모서리 뾰족한 선 (v1.16.13 사용자 지적 + 연산 역추적 요청)**: 원인 = ① 위쪽 수식 원 `TOP_R0 320`이 실제 유리(하늘 둥근 모양)보다 훨씬 넓어 ③ 구멍이 사진의 회색 안쪽 벽(창문 옆면)까지 뚫렸고, ② 곧은 윗선과 원이 안쪽 62px에서 각지게 만났으며, ④ 뚫린 벽이 하늘보다 어두워 그늘(반투명 검정) 쐐기로 보였다. 진단: 파일 위에 구멍 경계를 빨간 선으로 그려 보면 바로 보인다.
    - 고침: 위쪽(reference y ≤ 320)은 **사진의 하늘 경계를 줄마다 잰다**(가운데 하늘 색에서 바깥으로, 색 거리 > `SKY_TOL 40`이면 끝) → 중앙값 9 → **4차 곡선 맞춤**(반사광에서 잘못 잰 줄의 6px 계단 제거) → 곡선이 잰 경계 밖으로 못 나가게 → 끝 60px에서 수식 원으로 서서히 넘어감(3px 계단 제거). 회색 안쪽 벽은 액자로 남아 입체감도 사진 그대로.
    - 자체 점검에서 함께 찾은 것: 옆선 `L0 103·R0 581`이 실제 유리보다 3·2px 넓어 왼쪽 흰 테두리 반사광을 뚫음 → 재서 **107·578**, 정중앙 맞춤 `PAD_LEFT 15`(768x916, 유리 가운데 384.2 = 이미지 384.0). Dart `glassLeft/Right`·`padX`·`imageWidth`도 같이.
    - 점검(매번): `make_frame.py src out mask.png`로 구멍만 저장해 줄마다 2차 차분(꺾임) > 2px를 찾는다(위 첫 줄·아래 끝은 정상), 위 모서리 확대. 테스트 '액자 구멍 위쪽 가장자리 안쪽은 원본 사진의 하늘(안쪽 벽을 뚫지 않음)' — 예전 PNG는 71점 실패, 지금 0~2점. ⚠ 처음 쓴 '옆선 꺾임' 테스트는 예전 PNG도 통과해 원래 문제를 못 잡았다 → **테스트는 옛 결과물로 실패하는지 꼭 확인**.
  - **유리 가장자리 얼룩 (v1.16.14 사용자 지적 "표기한 부분 얼룩이 왜?", 눈 덮인 하얀 영상에서 드러남)**: 원인 = v1.16.11의 '사진에서 그늘 가져오기'(그 줄 하늘 밝기 80백분위보다 어두운 만큼 × 1.3, 가장자리 50px)가 아래쪽 **구름의 그늘진 부분까지 그늘로 보고** 반투명 검정으로 PNG에 찍었다(영상이 바뀌어도 같은 자리). 요트 영상은 어두워 안 보였다 → **미리보기는 밝은(흰·눈) 영상으로도 본다**.
    - 고침: 사진 밝기를 쓰지 않는다. 그늘 = max(`SHADE_MAX 0.45` × (1 − 가장자리 거리/`SHADE_BAND0 40`)^`SHADE_POW 2`, `TOP_SHADE_MAX 0.5` × (1 − 윗선 아래 거리/`TOP_SHADE_H0 28`)^2). 사진에서 그늘을 다시 가져오지 않는다.
    - 테스트 '유리 안 그늘은 가장자리에서 안쪽으로 고르게 옅어진다(얼룩 없음)'(y 300~780, 가장자리 안쪽 60px에서 알파가 다시 +4 넘게 오르면 얼룩) — 예전 PNG 143곳 실패, 지금 0.
  - **바깥 검정 그라데이션 (v1.16.15 사용자 지시 "외곽 부위 검정색 그라데이션 더 많이", 선택 "벽 전체")**: 파일 알파 × (바깥 끝에서 안쪽 거리 / `OUTER_FADE0 65`×S)^`OUTER_FADE_POW 1.6`. 갈색 벽이 바깥 끝 검정 → 안쪽 원래 색, 둥근 테두리는 그대로.
    - ⚠ 함정: 파일의 둥근 모양이 **이미지 끝에 닿아 있어** 거리 계산이 이미지 끝을 바깥으로 안 세 옆 가운데가 안 흐려졌다(미리보기에선 위 모서리만 흐려져 놓치기 쉬움) → `np.pad(…, 1)` 후 `distance_transform_edt`. 위·아래·옆 가운데 알파를 숫자로 찍어 확인.
    - 미리보기는 영상을 **유리 모양(mask.png, 앱 glassPath처럼 +3px)으로 잘라** 얹는다. 사각형 영상을 깔면 투명해진 바깥으로 영상이 비쳐 가짜 문제가 보인다.
    - 테스트 '액자 바깥 벽은 바깥 끝에서 안쪽으로 검정 그라데이션'(끝 3px < 30, 30px 30~200, 90px = 255) — 예전 PNG 실패 확인.
  - 사용자가 새 액자 이미지를 주면: ① 원본 사진과 배율·이동을 맞춰 보고(가운데 영역 회색조 차이 최소 탐색, 거칠게 0.005 → 0.001) ② 위 S·SHIFT·PAD를 고치고 ③ Dart 상수 ④ 테스트·요트 미리보기.
- **세로로 늘리기는 없앴다 (v1.16.2 사용자 지시 "액자 비율 원상복귀", 선택 "세로 늘림만 없애기")**: v1.16.1에서 `windowHeightFor`·`maxStretch 1.5`·`TripWindow(height:)`로 세로만 늘렸더니 액자가 너무 길쭉해졌다. 지금은 높이 = 폭 ÷ 사진 비율(684/851)만 쓴다. **액자는 비율을 바꾸지 않는다** — '더 크게'라는 요청이 오면 비율을 지킨 채 키우는 방법(폭 제한 풀기)을 먼저 제안하고, 늘린 모양은 시안으로 먼저 보여 준다.
- 2026-12-07 (15차): "아이콘 간격 일정, 액자 위 = 아이콘 위, 하단 버튼 액자에 부착, 휴대폰 비율(앱 창 9:16)" → 시안 1안 https://canva.link/l5b8hcyzw2mb9q4, "액자 기존 비율·간격 축소" → 2안 https://canva.link/v6bmkl4haibhlny → 사용자 "아니, 그전 상태로" + 선택 "앱 그대로(v1.16.2), 시안 버림". **앱은 v1.16.2 배치를 유지한다**(모드·테마 사이 큰 간격, 액자 가운데 배치, 창 크기 그대로). 9:16 창에서는 비율을 지키면 아래 1/3이 비는 문제가 있었다.
  - 시안은 실제 앱 캡처(PrintWindow)에서 아이콘·버튼을 잘라 붙이고 실제 액자 PNG를 쓰면 "캔바 디자인과 다르다"는 지적이 없다. 액자 간격은 PNG 끝이 아니라 보이는 테두리(알파>60 bbox: 27,26 ~ 657,825 / 684×851) 기준으로 잰다.
- **Canva 시안 절차 (빠른 방법, 2026-12-09 고침)**: 실제 에셋(액자 PNG·사용자 캡처)으로 PIL 목업(1920×1080, 제목 글자까지 이미지 안에)을 scratchpad에 그림 → `create-upload-url` → `curl -X POST -H "Content-Type: application/octet-stream" --data-binary @파일 <url>` → mediaId. **넣는 것은 `edit-design`으로**: `read-design(open_transaction:true, fields:[design_content, thumbnails])` → 페이지마다 기존 요소 `delete_element` + `insert_fill(page_id, asset_id, top 0, left 0, width 1920, height 1080)` → 돌려받은 썸네일이 내 PNG와 같은지 확인 → 사용자 승인 뒤 `commit`. 새 디자인이 필요하면 빈 디자인을 만든 뒤 같은 방법.
  - **⚠ `create-design(references=…)`는 이미지를 그대로 넣지 않고 AI가 새로 그린다** (2026-12-09: 액자 대신 자동차 문 사진이 나와 사용자 "시안 전혀 다르다, 왜 현재 액자 형태로 안 하고 다른 모델로 적용하지"). 링크를 주기 전에 **반드시 썸네일을 보고** 내 이미지와 같은지 확인한다.
- 첨부 이미지는 첫 메시지에 안 붙고 다음 메시지로 올 수 있다. 없으면 먼저 말하고, 오면 그 모양에 맞춘다.

### 유리 버튼 곡선 배치 시안 (2026-12-09 사용자 지시 "접는 아이콘 위치 좌하쪽으로, 펼치는 것은 좌하를 기준으로 타원 형태로 위·아래 이동, 캔바에서 시안 펼침·접힘 2장")
- 만드는 법 (2차, 사용자 "내가 첨부한 파일대로 위치 수정하고, 위치 수정된 액자 오른쪽 끝 중심으로 타원 형태로 펼쳤다 접었다"): `python tools/trip_frame/dock_mockup.py` (SRC = **사용자가 화살표를 그린 화면 캡처 26.png 그대로**, 570×707) → 현재 폴더에 `mock2_closed.png`·`mock2_open.png`(왼쪽 전체 화면 + 오른쪽 확대) → 위 Canva 절차(edit-design insert_fill). Canva 디자인 DAHdMzHrtWU 2장.
  - 사용자 캡처 위에 그린다: 액자 PNG를 376×448로 (74,47)에 다시 덮어 예전 AD를 지우고, 빨간 화살표 픽셀(r>35, r>g·1.3, r>b·1.3, 5px 넓힘)은 '검은 배경+액자'로 바꾼다(3배 키운 뒤 지우면 테두리가 남는다 → 원본 크기에서 지움).
  - 홈 위치는 캡처에서 직접 잰다: 아래 오른쪽 원 중심 (273,337), 반지름 146(밝기 단면에서 바깥 밝은 선 바로 안쪽 어두운 홈). 화살표 1 끝 = 원호 40° = 접힌 AD(28px, 70% 어둡게). 펼침 = 40°를 가운데로 위·아래 대칭(칸 간격 지름×1.12 ≈ 12.3°), 위→아래 AD · 🔇 · − · +, 캡슐이 원호를 따라 휨.
  - 화살표 읽기: 캡처 영역을 4배 확대 + 10px 격자·좌표 글자로 그려(scratchpad arrow.png) 보고 좌표를 읽는다.
- 곡선 = **유리 경로를 바깥으로 0.072×폭만큼 띄운 선**(측정한 홈: 유리 끝 0.829 → 홈 0.90). 오른쪽 곧은 구간(x = glassRight + off)과 아래 오른쪽 원(중심 (glassRight − bottomRadius, bottomCurveStartY), 반지름 bottomRadius + off). 그 선의 길이로 위치를 잰다: AD = 원호 38° 지점(좌하), 칸 간격 지름×1.12로 선을 따라 위로 🔇 · − · +.
- 그리기 함정: PIL 두꺼운 `line(joint='curve')`를 반투명으로 그리면 마디마다 검은 빗금이 생긴다 → 1px마다 원을 찍어(불투명) 레이어 전체에 투명도. `−`는 맑은 고딕에 없어 네모로 나와 선으로 직접 그린다.
- 1차(유리 경로 +0.072×폭, AD 38°, 위로만 펼침)는 Canva에서 AI 그림으로 바뀌어 폐기. 2차 시안 ② 승인(Canva 저장) → v1.18.3으로 앱에 넣음, 펼친 바는 사용자 추가 표시대로 시안보다 바깥(반지름 0.515).

### URL 모드 실제 확인 방법 (v1.18.0)
- 설정 파일 `OneDrive\문서\FlowSettings\trip_background.json`을 scratchpad에 백업 → **Python `json.dump`로** `mode:url`, `urls:[짧은 mp4 2개(w3schools mov_bbb.mp4 10초, movie.mp4 12초)]` 저장(bash printf로 쓰면 경로 `\` 이스케이프가 깨져 JSON 읽기 실패 → 조용히 빈 값 → 하늘만 보임) → `run_app.py --skip-build` → PrintWindow 캡처(창 제목 `Flow v1.18.0`) → 재생 버튼(타이머 정지면 영상도 멈춤)을 PostMessage로 누르고 3초마다 캡처 → 토끼→곰→(검은 화면 약 1초)→토끼 확인 → 백업 되돌리기.

## 액자 종류·볼록 렌즈·영상 끌어 옮기기 (v1.19.0, 2026-12-14 사용자 지시)
- 지시: "전철 창문, 잠수함 둥근 창문 3D, 비행기 조종석 창문 모두 만들어 설정창에서 변경, 볼록한 렌즈 ON/OFF" + "액자 안 영상 위치를 좌우상하 마우스로 이동".
- 파일: `lib/common/trip_look.dart` — 값 `TripFrame`(airplane·train·submarine·cockpit: 이름·아이콘·그림·크기·유리 자리·AD 원호)·`TripPan`(위치 계산). `lib/client/modes/trip_frame.dart` — 모양 `TripFrameShape`(`glassPath`·`dockArc`, TripFrame 확장)·`TripGlass`(유리 모양 자르기 + 렌즈, 파일·URL 공통), trip_look을 export. 영상 확장자·판정은 `lib/engine/media_files.dart` `MediaFiles`. 새 액자 = enum에 한 줄 + pubspec assets + PNG.
- 저장: `trip_background.json`에 `frame`(이름)·`lens`·`panX`·`panY`(-1~1). 없으면 비행기·끔·가운데(예전 파일 호환).
- **액자 그림 만들기**: Runway(app.runwayml.com → Tool → Image, GPT Image 2.6 Sunburst, 장수 4 → **1**, 장당 약 11크레딧)에서 "유리는 flat solid chroma green #00FF00, 반사 없음, 정면(orthographic)" 프롬프트 → Download → `tools/trip_frame/src_<이름>.png` → `python tools/trip_frame/cut_frames.py`가 초록(큰 덩어리만 — 계기판 초록 불빛은 남김)을 뚫고 유리 안 그늘·바깥 흐림을 넣는다. 출력된 glass 수치를 enum에 옮긴다.
  - 사용자 지시 "Runway에서 만들어라, 이미 PC에 로그인되어 있다": Runway MCP가 안 잡히면(ToolSearch `+runway` 결과 없음) 다른 방법으로 바꾸지 말고 **claude-in-chrome으로 로그인된 웹**을 쓴다. 3장 한 번에 성공, 약 5분.
  - 프롬프트 칸은 빈 오른쪽을 누른다(가운데 "add image references" 글자를 누르면 참조 창이 열린다).
  - 조종석은 원본 좌우를 8.5%씩 잘라 앞창을 키운다(세로로 긴 앱 창에서는 가로로 긴 액자가 작게 보임 — 전체 화면에서 크다).
- 볼록 렌즈(사용자 선택 "볼록 유리 느낌"): 영상 1.06배 + 가장자리 어둠 0.5 + 왼쪽 위 반사광 0.34 + 오른쪽 아래 0.14. 진짜 왜곡 아님(윈도우 Skia에서는 외부 영상 텍스처에 셰이더를 못 씀).
- 위치: 끌면 `TripPan.drag`, 놓으면 저장. 짧게 누르면 카운트. 넘치는 여유가 없는 쪽은 창의 18%(`minTravel`)까지 움직이며 **빈틈이 안 보일 만큼만 확대**. URL은 같은 식을 coverScript가 쓰고 `panScript`로 보낸다(끄는 중에는 마지막 위치만). 설정 '영상 가운데로'(옮겼을 때만 보임)로 되돌림.
- AD 원호 수치는 TripUrlWindow 상수에서 `TripFrame.dockCenter·dockClosed·dockOpen`으로 옮김(비행기 값 그대로).
- 실제 확인: trip_background.json 백업 → frame·lens 바꿔 `run_app.py --skip-build` → PrintWindow 캡처 → 복원. 끌기는 PostMessage를 **쉬지 않고** 보낸다(사이에 sleep을 넣으면 실제 마우스가 창 밖이라 WM_MOUSELEAVE로 끊겨 안 움직인 것처럼 보임).
- 테스트 `test/trip_frame_test.dart`(유리 덮음·빈틈 없음·저장·끌기·설정).

- **타이머 기본 시간 = 3:00:00** (v1.20.1 사용자 지시 "설정의 타이머 시간 설정 기본 3:0:0"): `MainArea.defaultTimerSeconds = 3 * 3600` 한 곳 → `_maxSeconds`·`_currentSecondsNotifier` 처음 값. 설정에서 바꾼 값은 저장 안 함(그 실행 동안만, 사용자 선택). 시험 `test/default_timer_test.dart`.

## 시계 원 안 'Deep Think 3Hour' (v1.20.0)
- 사용자 지시 "화면 모드에서 원안의 시간 위쪽에 'Deep Think 3Hour' 글자중 '3H' 빨간색", 사용자 선택: 고정 문구, 크기 = 시간 숫자의 약 1/3.
- `ClockDisplay`(normal·slim 첫 60초 공용) Stack에서 시간 글 다음·마커 앞에 `Transform.translate(0, -원×deepThinkOffset 0.2)` + 폭 원×0.6 + `DeepThinkText(clockText)` 글자 원×0.075(시간 0.22의 약 1/3) w700 textColor 0.8.
- Trip 모드 문구 '2027 Deep Think 3Hour'는 flow-top-bar 'Deep Think 줄'. 테스트 `test/deep_think_test.dart`.
