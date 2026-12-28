---
name: flow-top-bar
description: Flow 메인 화면 왼쪽 세로 컨트롤 아이콘(ControlColumn, lib/widgets/control_column.dart)과 상단 표시부(TopBar, lib/widgets/top_bar.dart)의 컨트롤 아이콘(+ 접기/펼치기, Daily, 알아차림, 모드, 테마, 메모, 끝장 리스트, 설정), 아이콘 크기·간격, Daily 스케줄 박스 폭, 목표 제목·티커 배치를 만들거나 고칠 때 먼저 불러온다. "상단바", "상단 아이콘", "컨트롤 아이콘", "Daily 아이콘", "모드/테마 버튼" 요청에 사용한다.
---

# 메인 화면 상단바 (TopBar) 규격

이 문서만 보고 같은 결과를 다시 만들 수 있어야 한다. 테스트: `test/top_bar_test.dart`.

## 목표 원칙 (02.Project 공통, 사용자 지시 2026-12-10) — 원본 `C:\AppProject\02.Project\목표원칙.md`
- 목표: 사용자와 함께 앱·웹을 수익화해 **캐시** 확보 — ①정확한 고객 ②필요한 것·페인포인트 ③경쟁사 잠재고객·틈새 ④틈새 1등 앱 ⑤탁월한 마케팅.
- 찾기로 끝내지 않는다: 만들었을 때 효과를 **수치화**(고객 수·전환율·매출·비용·마진, 근거·가정 표시). **마진 50% 이상이 아니면 만들지 않는다.**
- **공통 규칙(Mother)**: 시작 전 `C:\AppProject\02.Project\Mother\.claude\skills\project-common\SKILL.md`를 읽고 따른다 — 저장 용량 관리(사진·영상·자료 1GB 넘으면 오래된 것부터 D:\AppProjectData\<프로젝트>로, 코드는 안 옮김: `용량정리.py` 실행) 등.



## 화면 전체 2/3 축소 (2026-12-07, v1.14.1)
- main.dart가 TopBar 전체를 `ScaledArea(scale: TopBar.displayScale = 2/3)`로 감싸 줄여 그린다(모든 모드). 이 skill의 크기·간격 수치는 **줄이기 전** 값이며 그대로 유지한다. 자세한 내용: `flow-display-modes`.
- 버튼(ClayButton)은 반투명 유리 효과다(v1.14.2, 규격은 `flow-display-modes`).
## 화면 배치 (2026-12-07 사용자 지시, v1.16.0, 모든 모드)
- 사용자 지시: "상단 아이콘 수평열을 수직으로 배치, 컨트롤 라인 아이콘은 항상 위에(= 메인화면 위쪽 1번째, 겹쳐 보이면 안 됨), Daily 박스가 있을 때·없을 때 오토레이아웃". 질문 답: "아이콘을 왼쪽 세로 줄로, 모든 모드".
  - "항상 위에"를 처음엔 '창문 앞에 겹쳐 그리기'로 물었는데 아니었다. **사용자의 '위'는 화면 배치 순서(맨 위 첫 자리)일 수 있다 → 겹침(z순서)으로 짐작하지 말고 선택지에 둘 다 넣는다.**
- main.dart(v1.16.0): `SafeArea > Row(start)[ ControlColumn, Expanded(...) ]` → v1.16.1부터 모바일 영역 Stack(`flow-display-modes` '모바일 영역'). 예전처럼 TopBar를 Positioned로 겹쳐 그리고 본문을 SizedBox로 내리지 않는다 → 높이가 바뀌면 본문이 저절로 따라간다.
- **ControlColumn** (`lib/widgets/control_column.dart`): 순서 − 접기 · Daily(`calendar_today_rounded`) · 알아차림(`psychology_outlined`) · 모드(`dashboard_customize`+이름) ‖ 큰 간격 ‖ 테마(`palette_outlined`) · 메모(원) · 끝장 리스트(원) · 설정(원).
  - 크기 `iconSizeFor(screen)` = 예전 가로 줄 규칙 그대로: min((폭/(2/3)−40).clamp(200,800), 24+(높이×0.25).clamp(90,165)) × 0.28 × 2/3 × 2/3.
  - 간격 = 지름 × `gapRatio` 0.34(예전 12/35), **모든 아이콘 사이 같은 간격**(v1.16.3 사용자 지시 "접기버튼 리스트 공간 제거", 2번째 캡처에 X 표시 → 예전 '모드·테마 사이 70, 줄이지 않는다' 규칙과 `modeThemeGapRatio`를 없앴다). 바깥 여백 지름 × `edgeGapRatio` 0.3.
  - **접기(−/+) 버튼 = 열 맨 아래**(v1.16.3 사용자 지시 "접기버튼 밑으로 이동" + 선택 "화면 맨 아래 왼쪽"): `Padding > SizedBox(열 폭) > Column[ Expanded(FittedBox(scaleDown, topCenter, 아이콘 7개)), 간격, 접기 버튼 ]`. 아이콘 순서 Daily·알아차림·모드·테마·메모·끝장·설정 → (빈 공간) → 접기. 접어도 7개는 자리를 지키며 숨고 접기 버튼 위치는 그대로.
  - **8개 모두 같은 크기 원형**(v1.16.1 사용자 지시 "아이콘 모양 원형으로 모두 동일", "기존 아이콘 유지"): 모두 `isCircle: true`, 아이콘은 예전 그대로. 모드 버튼은 글자 없이 아이콘만, 툴팁 `모드: TRIP`. 열 폭 = 지름(`widthRatio` 1). `outerWidthFor(지름)` = 여백 포함 폭.
  - 위치: 화면 가운데 9:16 모바일 영역의 왼쪽(창 맨 왼쪽 끝이 아님, v1.16.1). 배치 구조는 `flow-display-modes`의 '모바일 영역'.
  - **아이콘 7개는 아래쪽, 접기 버튼 바로 위**(v1.16.4 사용자 지시 "접기펴기 리스트는 하단으로 옮기고"): FittedBox `alignment: bottomCenter`. 설정 아래 끝~접기 위 끝 = 간격 하나.
  - **접기 버튼 높이 = 하단 버튼 줄 가운데**(v1.16.5 사용자 지시 "접기펴기 버튼 위치는 우측의 버튼과 수평 중앙 정렬", 그림에 빨간 가로선): main이 `ControlColumn(toggleCenterFromBottom: 높이×0.02 + SetGroup.heightFor(폭, 높이, playScale)/2)`를 넘기고, 열의 아래 여백 = 그 값 − 지름/2. `SetGroup.buttonSizeFor`·`heightFor`는 SetGroup이 쓰는 것과 같은 static 계산이라 둘이 어긋나지 않는다. 테스트 '접기 버튼 가운데 = 하단 버튼 줄 가운데 높이'(1px 이내).
  - **재생하면 접고 어둡게**(v1.16.6 사용자 지시 "플레이가 되면 하단의 아이콘을 어둡게, 리스트가 펼쳐져 있으면 접어라", 선택 "왼쪽 아이콘 줄" · "35% 밝기, 마우스 올리면 밝게"): main이 `ValueListenableBuilder(_isRunningNotifier)`로 `ControlColumn(playing:)`을 넘긴다. `didUpdateWidget`에서 **재생이 시작되는 순간에만**(false→true) 펼쳐져 있으면 `_toggle()` — 재생 중 사용자가 다시 펼치는 것은 막지 않는다. 어둡게는 공용 위젯 `lib/widgets/dim_when_playing.dart`(`DimWhenPlaying(dim:, child:)`, `dimOpacity 0.21`(v1.16.6 0.35 → v1.16.7 사용자 지시 "40% 더 어둡게" 0.21), `fadeDuration 300ms`, 마우스 올리면 1.0, 어두워도 눌림)로 SetGroup 전체와 접기 버튼을 감싼다. 위 아이콘 7개는 접혀 있으니 감싸지 않는다. **재생 버튼 안 물(진행 표시)은 어둡게 하지 않는다**(v1.16.8 사용자 지시 "플레이 버튼 안쪽에 채워지는 표시는 밝게"): main은 `DimWhenPlaying.builder(dim:, builder: (ctx, opacity) => SetGroup(controlOpacity: opacity))`로 밝기만 넘기고, SetGroup이 리셋·소리 버튼과 `WaterFillButton(controlOpacity:)`의 ClayButton·아이콘만 `DimWhenPlaying.fade(opacity, …)`로 감싼다. 물 레이어는 감싸지 않는다. 부모에 Opacity를 걸면 자식 일부만 밝게 할 수 없으니 이 방식을 쓴다. 테스트 '재생 중 하단 버튼은 어둡고 재생 버튼 안 물은 원래 밝기'.
  - **아이콘 줄 가로 위치 = Daily 박스 왼쪽 끝** (v1.17.0 사용자 지시 "좌측 열기닫기 아이콘 수직 중앙은 스케줄 끝단과 일치", 선택 "버튼 세로선 = 박스 왼쪽 끝", 높이는 그대로 아래): main의 `Positioned(left: _controlColumnLeft(...))` = `TopBar.dailyLeftFor(모바일 영역 폭, colW) − colW/2`(0 아래로는 안 감). `dailyLeftFor` = `colW + (barMax − barWidthFor(barMax))/2 × displayScale`, barMax = (영역 폭 − colW)/displayScale — 표시부가 `Padding(left: colW) + ScaledArea(왼쪽 위 기준 2/3)` 안에서 바를 가운데 두는 것과 같은 계산. 아이콘 줄이 Daily 박스·본문 왼쪽과 반쯤 겹치는 것은 의도(세로선 맞춤). 테스트 '왼쪽 아이콘 줄 가운데 x = 화면의 Daily 박스 왼쪽 끝'(창 3가지).
  - **전체 화면 버튼** (v1.17.1 사용자 지시 "전체화면 아이콘 및 기능, Daily 박스 오른쪽 끝에 수직으로 맞추어 정렬, 화면 오른쪽 아래", 그림: 영상 플레이어 ⛶): `lib/widgets/full_screen_button.dart` `FullScreenButton(fullScreen, playing, size, theme, onPressed)` = 왼쪽 아이콘과 같은 원형 `ClayButton`(primaryColor, textColor, 지름 = `ControlColumn.iconSizeFor`), 아이콘 `fullscreen` / 켜져 있으면 `fullscreen_exit`, 툴팁 `전체 화면 (F11)` / `전체 화면 끝내기 (Esc)`, `DimWhenPlaying`(재생 중 21%, 마우스 올리면 밝게). 자리: main 모바일 영역 Stack의 `Positioned(left: _fullScreenButtonLeft = TopBar.dailyRightFor(영역 폭, colW) − 지름/2, bottom: _bottomButtonCenter − 지름/2)` → **버튼 가운데 x = Daily 박스 오른쪽 끝, 높이 = 왼쪽 접기 버튼·하단 버튼 줄 가운데**(왼쪽 아이콘 줄과 좌우 대칭). Daily 박스를 꺼도 같은 자리. 데스크톱에서만. 상태 `_isFullScreen`, `_setFullScreen([on])`(windowManager), 집중모드가 켜고 끌 때도 맞춘다. 키(main 바깥 Focus onKeyEvent, 집중모드 중 제외): **F11 켜기/끄기, Esc 끄기**(전체 화면일 때만) — 그림의 `F`는 카운터 단축키·글 입력과 겹쳐 쓰지 않음(사용자 선택). 테스트 '왼쪽 아이콘 줄 가운데 x = 화면의 Daily 박스 왼쪽 끝'(오른쪽 버튼도 함께), '전체 화면 버튼: …'.
  - **버전 표시** (v1.17.2 사용자 지시, 그림: ⛶ 왼쪽 빨간 자리): `lib/widgets/version_label_button.dart` `VersionLabelButton(playing, fontSize, onPressed)` = `appVersionDateLabel`(`v1.17.2_2026-12-08`) 글자, `textColor` 0xFFAAB3C1 고정(앱 바탕은 늘 검정 — 테마 글자색을 쓰면 밝은 테마에서 안 보임), 글자 = 아이콘 지름 × 0.32(11~16), 고정폭 숫자, `InkWell`(key `versionLabel`, 툴팁 `버전관리.txt 열기`), `DimWhenPlaying`. main은 전체 화면 버튼과 한 `Positioned(right: 영역 폭 − 버튼 왼쪽 − 지름)` 안 `Row[버전 표시, 8(versionLabelGap), 전체 화면 버튼]` → 버튼 자리는 그대로, 글자는 버튼 세로 가운데. **글자 최대 폭** = 전체 화면 버튼 왼쪽 − (영역 가운데 + `SetGroup.visibleWidthFor`/2) − 간격×2, 넘으면 `FittedBox(scaleDown)`로 줄인다(v1.17.2 캡처: 창 폭 812에서 글자가 소리 버튼과 겹쳤음 — 새 글자를 하단 줄에 넣을 때는 실제 창 캡처로 겹침을 본다). 누르면 `VersionNotes.open`(flow-versioning '버전관리.txt') — **메모장으로 파일만 연다**(v1.18.4 사용자 지시 "버전 버튼을 누르면 파일만 열리게, 폴더를 열지 말 것": 예전 `explorer /select` 줄을 뺐다).
  - **Daily 유리 글자** (v1.18.4 사용자 지시 "Daily 표시 숫자·글자 글래스 투명 스타일"): 시계·시작/끝 시간 2줄·일정 글을 `DailyScheduleBox.glass()` = `ShaderMask(dstIn, 위→아래 흰색 1 → `glassBottomAlpha` 0.5, `glassFadeStart` 0.3부터)`로 감싸고 글자 `shadows: glassShadows(text)`(흰 빛 0.35·흐림 5 + 검은 그림자 0.45·흐림 2·아래 1). 글자 **색은 그대로** 둬서 재생 중 80% 규칙·테스트가 그대로 맞다(글자에 그라데이션 페인트를 직접 넣으면 color가 없어져 깨짐). 테스트 '재생 중 Daily 박스는…'에 dstIn 가림막 4개·그림자 검사.
  - **Daily 시계 `:` 깜빡임** (v1.17.0 사용자 지시): `DailyScheduleBox` 시간 글자 = `Text.rich(key dailyClock, [HH, ':', mm])`, `:`는 `colonVisibleAt(t)` = 짝수 초면 글자색, 홀수 초면 `Colors.transparent`(자리는 그대로라 숫자가 흔들리지 않음). main이 1초마다 `_currentTime`을 새로 넘기므로 타이머를 따로 두지 않는다. 테스트 'Daily 시계 콜론은 1초마다 깜빡인다'.
  - **Daily 박스도 재생 중 어둡게**(v1.16.9 사용자 지시 "위의 스케줄도 하단 아이콘과 같이 플레이 시 25% 밝기, 글자는 80%, 마우스 올리면 밝게"): main이 TopBar를 `ValueListenableBuilder(_isRunningNotifier)`로 감싸 `TopBar(playing:)`을 넘기고, TopBar가 `DimWhenPlaying.builder(dim: playing, builder: (ctx, dimmed) => DailyScheduleBox(dimmed: dimmed))`. builder는 이제 밝기 대신 `bool dimmed`를 넘긴다(SetGroup은 `dimmed ? dimOpacity : 1`). DailyScheduleBox는 `TweenAnimationBuilder`(fadeDuration, easeOutCubic)로 바탕·테두리·그림자·시계 칸·시간 칸 알파에 `playingBoxOpacity 0.12`(v1.16.9 0.25 → v1.16.16 사용자 지시 "글자·숫자·× 빼고 배경 지금보다 어둡게", 선택 12%), 글자·×에 `playingTextOpacity 0.8`을 곱한다 — 박스 전체 Opacity를 쓰면 글자도 25%가 되어 안 된다. 테스트 '재생 중 Daily 박스는 바탕 25%·글자 80%, 마우스를 올리면 원래 밝기'. 테스트 '재생이 시작되면 아이콘 줄이 접히고 접기 버튼이 어두워진다', 'DimWhenPlaying: 재생 중 35%, 마우스를 올리면 원래 밝기'.
  - **펼침 애니메이션**(v1.16.4 사용자 지시 "밑에서부터 일정 시간을 가지고 차례대로 부드럽게 수직으로 밑에서 위로 펼쳐라" + 선택 "0.06초 간격"): AnimationController 하나(`unfoldDuration` = 0.06×6+0.25 = 0.61초, 시작 value 1). 아래에서 n번째(설정 0 … Daily 6) 아이콘은 `Interval(0.06n/전체, +0.25/전체, easeOutCubic)`로 `Opacity` + 아래에서 지름×`riseRatio`(0.6) 올라오는 `Transform.translate`. 접으면 `reverse()`라 위(Daily)부터 사라진다. 접힌 동안 `IgnorePointer`. 간격(SizedBox)은 애니메이션하지 않아 자리는 그대로.
  - 테스트 '펼칠 때 아래에서 위로 차례대로…': 150ms 시점 설정 > 끝장 > Daily(0), 끝나면 모두 1, 접을 때 Daily가 먼저 사라짐.
  - 창이 낮으면 `FittedBox(scaleDown)`로 아이콘 7개를 줄인다(auto_layout_test가 800×400까지 설정 아이콘이 창 안인지 본다).
  - − 접기: `Visibility(maintainSize…)`로 자리는 두고 숨긴다(− 위치 그대로, 2026-11-24 규칙 유지).
- **TopBar** (`lib/widgets/top_bar.dart`)는 아이콘 없이 위에서부터 `Column[ Daily 박스(있을 때) → 12 → 목표 박스 → 10 → STEP 박스 ]`, 위 여백 `topGap 24`, 아래 `bottomGap 8`.
  - 높이 `TopBar.heightFor(maxWidth, maxHeight, showDailyScheduleBox:, showGoalBars:)` = 보이는 것만 더한다(Daily 76+12, 목표·STEP = 줄높이×2+10). main이 ScaledArea의 unscaledHeight로 쓴다. `showDeepThink:`(v1.20.0) 켜면 `deepThinkHeight 34 + deepThinkGap 10` 더함.
  - **Deep Think 줄**(v1.20.0 사용자 지시 "액자모드 Daily 스케줄 표시 박스 밑에 '2027 Deep Think 3Hour' 글자중 '3H' 빨간색"): `TopBar(showDeepThink: !showGoalBars)` = Trip(액자) 모드에서만, Daily 박스+간격 바로 아래 가운데 `DeepThinkText(DeepThinkText.tripText)` 24 w700 textColor 0.8, 폭 barWidth·높이 34. heightFor·TopBar 두 곳에 같은 값을 넘긴다. 글 모양 공용 위젯 `lib/widgets/deep_think_text.dart`(고정 문구, '3H'만 `Colors.redAccent`, FittedBox scaleDown 한 줄).
  - 바 폭 `barWidthFor` = (maxWidth − 12×2).clamp(120, 900), 가운데 정렬. Daily·목표·STEP 셋 다 같은 폭(테스트).
  - 글자 `tickerFontSizeFor` = 예전 규칙(창 기준 base, 바 폭×0.045로 줄임, 최소 11), 줄 높이 = ×1.5. static이라 main도 높이를 미리 안다.
  - `showGoalBars` false(Trip 모드)면 목표·STEP을 그리지 않고 그 높이도 뺀다.
- 없앤 것: 아이콘 행을 재서 목표바를 −~설정 끝에 맞추던 `_measureIconsRow`·`_barLeft/_barWidth`·`goalGapRatio`(아이콘 행~목표 간격 1/2), TopBar의 아이콘 콜백 인자(onDailyPressed 등, onToggleDisplayMode, currentModeName). 아래 옛 절의 "−/+ 버튼 왼쪽 끝 ~ 설정 오른쪽 끝" 정렬 규칙은 더 이상 쓰지 않는다.
- 테스트: `top_bar_test` '컨트롤 아이콘은 왼쪽 세로 줄…'(위→아래 순서, 같은 x, 열 폭 고정, 접기), '목표·STEP 바는 같은 폭…'(Trip이면 없고 높이 감소, Daily 켜면 +88), Daily 박스 = STEP 바 좌우 끝.

## 목표 표시바 = ITEM FINISH 바 (2026-11-24 사용자 지시 "목표 표시바, item finish 바의 사이즈·위치·글자크기 동일")

- `GoalTitleDisplay`: 높이 `fontSize * 1.5`(티커 줄 높이와 같음), 패딩 없음, Row `start`·`max`, `목표: `·입력 글·힌트 모두 `fontSize`(예전 0.9/0.85 배율 없앰), 굵게.
- `TopBarTicker` 글 영역 Container `alignment: centerLeft`(예전 center라 짧은 `ITEM FINISH`가 가운데에 있었음).
- 두 바 모두 `left: _barLeft, width: _barWidth`, 같은 `tickerFontSize`. 테스트가 크기가 같은지 본다(2026-11-25부터 ITEM FINISH는 가운데 깃발 아이콘이라 글자 시작 x 비교는 없앰).

## STEP > 박스 글자 (2026-11-25 사용자 지시)

- 티커 글자(`ITEM FINISH`, `STEP > n. …`)는 목표 박스 글자의 **2/3** (`TopBarTicker.textScale`). 박스 높이·itemExtent·위아래 버튼 크기는 `fontSize` 기준 그대로라 STEP 박스 위치·크기는 그대로다.
- 그래서 "목표 바와 ITEM FINISH 글자 크기 같음" 규칙은 이제 "ITEM FINISH = 목표 × 2/3"이다. 크기·글자 시작 x는 여전히 같다. 테스트가 둘 다 검사한다.

## 🎯 보내기 전·후 아이콘 슬라이드 (2026-11-25 사용자 지시 "목표도 동일하게 끝장리스트에서 메인화면 보내기를 누르면 보이게, 목표 아이콘과 FINISH 아이콘은 보내기 전에는 모두 우측에 있다가, 누르면 서서히 좌측으로 표시할 글자와 같이 움직인다")

- 상태: `active = !_showInitialMessage`(TopBar). 티커는 `showInitialMessage`로, `GoalTitleDisplay`는 `active:`로 받는다(기본 false).
- 보내기 전(active false): 과녁 아이콘은 목표 박스 **오른쪽 끝**, FINISH 아이콘은 STEP 박스 **오른쪽 끝**. 목표 글·STEP 글은 박스 오른쪽 밖에 있어 `ClipRect`로 보이지 않는다.
- 🎯 누르면(active true): 두 아이콘이 `TopBarTicker.slideDuration`(1800ms — 2026-11-25 사용자 지시 "이동 속도 지금의 1/2"로 900ms에서 늘림) 동안 `Curves.easeInOutCubic`로 왼쪽 끝까지 움직이고, 글은 **아이콘 오른쪽(간격 fontSize*0.4)에 붙어 함께** 들어온다. 닫으면(선택 해제) 반대로 오른쪽으로 돌아간다.
- **아이콘 크기 = 박스 높이 × 0.95** (2026-11-25 사용자 지시 "아이콘 지금의 2/3": 0.95×1.5 → ×2/3). `TopBarTicker.finishIconScale`·`GoalTitleDisplay.iconScale` 둘 다 같은 값.
- **세로 정렬 = 아이콘을 글자 가운데에** (2026-11-25 사용자 지시 "아이콘과 표시 글자는 높이 중앙 정렬" → 지적 "글자 중앙이 맞지 않는다"(스크린샷에 빨간 선) → "그냥 아이콘 위치만 변경하면 안되나?"). 글자는 손대지 않고 **아이콘만 옮긴다**. 목표 TextField는 `textAlignVertical: center`, 글자·힌트 `height: 1.0` 그대로.
  - 과녁: `top = (박스 높이 − 아이콘)/2 + 박스 높이 × GoalTitleDisplay.iconDropRatio(0.155)`. 실제 윈도우 앱에서 목표 입력칸 글자는 박스 가운데보다 박스 높이의 약 15%(1280×800에서 5.3px) 아래에 그려진다(글자 크기 100·130·160% 모두 같음).
  - FINISH: `top = (박스 높이 − 아이콘)/2 + 아이콘 × FinishFlagIcon.flagCenterDrop(0.5 − 0.36 = 0.14)` → **깃발 가운데**(아이콘 위 72%의 가운데)가 STEP 글자 가운데(=박스 가운데)에 온다. 사용자는 FINISH 글자 포함 전체가 아니라 깃발 그림을 기준으로 본다. 아래 FINISH 글자는 조금 내려가지만 잘리지 않는다.
  - 처음엔 글자 쪽(Strut 끄기, OverflowBox로 입력칸 가운데 맞춤)을 고치려다 효과가 없거나 작아 되돌렸다. 글자 위치를 고치려 하지 말고 아이콘을 옮긴다.
- **실제 앱 픽셀 검사** `integration_test/top_bar_center_test.dart` (dev_dependencies에 `integration_test: sdk: flutter`): `flutter test integration_test/top_bar_center_test.dart -d windows [--dart-define=TEXT_SCALE=1.3]`(약 30초). 실제 윈도우 글꼴·DPI(이 PC 1.25)·윈도우 "텍스트 크기"(이 PC 130%, `HKCU\Software\Microsoft\Accessibility\TextScaleFactor`)로 TopBar를 그려 RepaintBoundary 픽셀에서 글자·과녁·깃발(흰 픽셀만)의 세로 가운데를 재고 차이 2px 미만이면 통과. 결과 `build/top_bar_center_report.txt`, 그림 `build/top_bar_center.png`(검은 바탕). 일반 `flutter test`의 Ahem 글꼴은 위아래 대칭이라 이런 치우침이 안 보이고, FontLoader로 맑은 고딕을 넣어도 실제 앱과 달랐다 → 글자 위치 문제는 이 검사로 본다.
- **목표 글은 좌우만 자른다** (2026-11-25 사용자 지적 "목표 박스 안 글자 하단이 잘려 보인다"; 원인: 1.6.0에서 밀려 들어오는 글을 숨기려고 넣은 `ClipRect`가 박스 높이(글자×1.5)에서 위아래까지 잘라, 맑은 고딕 굵은 글자의 아래가 잘림 — 테스트 글꼴 Ahem은 딱 맞아 테스트로는 안 보임). `ClipRect(clipper: HorizontalOnlyClipper())`(Rect(0, −h, w, 2h)). STEP 박스의 ClipRect는 위아래 줄이 보이면 안 되므로 그대로 둔다.
- 구현: 바깥 `SizedBox(박스 폭, 박스 높이)` → `Stack(clipBehavior: none)[ Positioned.fill(ClipRect(Stack[ Positioned(left: iconLeft+아이콘폭+간격, 글) ])), Positioned(left: iconLeft, 아이콘) ]`. iconLeft = `(박스 폭 − 아이콘 폭) × (1 − t)`, t는 `TweenAnimationBuilder<double>(tween: Tween(end: active ? 1 : 0))`의 진행값.
  - **AnimatedPositioned를 쓰지 않는 이유**(사용자에게 보인 문제는 아니고 테스트에서 잡음): 시작 직후 목표바 폭을 다시 재면(700→592) AnimatedPositioned가 새 위치로 0.9초 동안 미끄러져, 🎯를 안 눌러도 아이콘이 움직였다. 진행값만 애니메이션하면 폭 변화는 바로 반영되고 🎯 상태 변화만 서서히 움직인다.
  - STEP 글 폭 = 박스 폭 − 아이콘 폭 − 간격 − 조작 버튼 폭(85). 조작 버튼(↑↓×)은 active일 때 오른쪽(`top: 0`).
  - `FinishFlagIcon.widthFor(height) = height*0.72*1.5`로 아이콘 폭을 밖에서 계산한다.
- 테스트(`🎯로 보내면 아이콘이 글과 함께 왼쪽으로 움직인다`): 보내기 전 깃발은 오른쪽 끝·과녁은 "목표" 글자와 함께 오른쪽 끝(2026-11-26)·글은 박스 밖, 절반 시간에 깃발이 중간 위치·글이 깃발 오른쪽 20 이내, 끝나면 두 아이콘 왼쪽 끝·글은 아이콘 오른쪽 박스 안, 선택 해제하면 다시 오른쪽.

## "목표:" = 과녁 아이콘 (2026-11-25 사용자 지시 "목표: 글자 첨부된 아이콘으로 변경, 하단(FINISH 아이콘) 설정과 동일")

- `GoalTitleDisplay`의 `목표: ` 글자 대신 `Image.asset(GoalTitleDisplay.iconAsset = 'assets/images/goal_target.png')`(툴팁 `목표`) + 간격 `fontSize*0.4` → `목표` 글자(2026-11-26, 아래 절) → 간격 → 제목 입력칸.
- 크기는 아래 FINISH 아이콘과 같다: `GoalTitleDisplay.iconScale = 0.95 * 1.5` × 박스 높이. Row 안 자리는 `SizedBox(폭 = 아이콘 크기, 높이 = 박스 높이)` + `OverflowBox`로 **위아래로 넘치게** 그린다(박스 위치·높이 그대로). 1280×800에서 설정 아이콘·FINISH 깃발과 겹치지 않는다(테스트).
- 에셋 만들기: 첨부 PNG를 PIL로 네 모서리에서 `floodfill(thresh=40)`해 바깥 흰 바탕만 투명하게(안쪽 흰 띠는 그대로) → `getbbox()`로 자르고 정사각형 투명 캔버스 가운데에 붙여 저장. 어두운 바탕에 합성한 미리보기를 Read로 확인. `pubspec.yaml` assets에 경로 추가.
- 테스트: `목표: ` 글자 없음, 에셋 Image 하나, 높이 = 깃발 높이, 왼쪽 끝 = 목표 박스 왼쪽, 위 끝 ≥ 설정 아이콘 아래, 아래 끝 ≤ 깃발 위.

## ITEM FINISH = 깃발 아이콘 (2026-11-25 사용자 지시, 첨부 이미지 "엇갈린 체크무늬 깃발 + FINISH")

- "ITEM FINISH" 글자 대신 `FinishFlagIcon`(`lib/widgets/finish_flag_icon.dart`). 1.5.1~1.5.3에는 가운데에 있다가 🎯 누르면 사라졌지만, 1.6.0부터는 위 "🎯 보내기 전·후 아이콘 슬라이드" 규칙(보내기 전 오른쪽, 보내면 STEP 글과 함께 왼쪽)을 따른다.
- `FinishFlagIcon(height: viewportHeight * TopBarTicker.finishIconScale, …)` — `finishIconScale = 0.95 * 1.5` (2026-11-25 사용자 지시 "아이콘 지금의 1.5배"). 박스보다 크므로 `OverflowBox(maxHeight: 그 높이, alignment: bottomCenter)`로 감싸 **아래 끝은 박스 아래 끝, 위로 넘치게** 한다. 티커 Stack은 `clipBehavior: Clip.none`, ClipRect는 STEP 목록(ListView)에만 둔다(아이콘까지 감싸면 잘림). STEP 박스 위치·크기는 그대로. 1280×800에서 아이콘 위 끝(137.6)은 목표 박스 아래 끝(120.7)보다 아래라 겹치지 않는다. poleColor: theme.textColor, textColor: theme.accentColor, 툴팁 `ITEM FINISH`. 위 72% = 깃발(폭 = 높이×1.5, `CustomPainter`), 아래 = `FINISH`(w900, 자간 2, 깃발 폭의 80%에 FittedBox).
- 깃발 그리기: 설계 좌표 120×80, 왼쪽 깃대 (50,3)→(74,79) 굵기 4 둥근 끝, 깃발 네 모서리 (50,3)·(62,44)·(6,56)·(1,14)를 쌍선형으로 7×5칸 나눠 흑/백 번갈아 칠하고 흰 테두리 1.5. 오른쪽은 x → 120−x 반전(깃대가 X로 교차).
- 모양 확인법: 임시 테스트에서 `RepaintBoundary`+`matchesGoldenFile` 후 `--update-goldens`로 PNG를 만들어 Read로 보고 지운다(테스트 글꼴이라 글자는 네모로 보임). 첫 버전은 깃발이 작고 글자가 넓어서 비율을 고쳤다.
- 테스트: `ITEM FINISH` 글자 없음, `FinishFlagIcon` 하나, 가운데 x가 티커 가운데와 1 이내, 높이 = 티커 높이×0.95×1.5, 깃발 가운데 = 티커 세로 가운데, 위 끝이 설정 아이콘·목표 박스보다 아래.

## 주의

- `dart format`은 **바꾼 파일만** 지정한다. `lib/widgets/*.dart`처럼 한꺼번에 돌리면 손대지 않은 14개 파일이 바뀌어 analyze 경고가 늘어난다(2026-11-24 실수, `git checkout`으로 되돌림). **top_bar.dart·top_bar_ticker.dart는 원래 포맷되지 않은 파일이라 바꿨어도 `dart format`을 돌리지 않는다** — 2026-11-25에 돌렸더니 파일 전체가 바뀌고 curly_braces 경고 4개가 늘어 `git checkout` 후 고친 부분만 다시 넣었다.

## "목표" 글자 (2026-11-26 사용자 지시 "메인화면 목표 아이콘 다음에 목표 글자 추가")
- `GoalTitleDisplay.label = '목표>'`(2026-11-26 사용자 지시 "목표 → 목표>, 하단 글자 크기와 동일")를 과녁 아이콘 바로 뒤(간격 `fontSize*0.4`)에 둔다. 글자 크기 = **하단 STEP 글자와 같은 `fontSize × TopBarTicker.textScale`(2/3)**, 굵게, height 1.0, textColor (처음 1.7.0에는 '목표'·목표 입력 글 크기였음), `Positioned(top 0, bottom 0) + Align(centerLeft)`.
- **세로 위치** (2026-11-26 사용자 지적 스크린샷 "목표>의 중앙 위치로 배치"; 원인: 일반 Text는 박스 가운데에 그려지는데 목표 입력 글(TextField)과 과녁 아이콘은 박스 높이 × `iconDropRatio`(0.155)만큼 아래라 "목표>"만 위로 떠 보였음): "목표>" Positioned를 `top: labelDrop, bottom: -labelDrop`(labelDrop = 박스 높이 × iconDropRatio)으로 내린다. 실제 앱 픽셀 검사(`integration_test/top_bar_center_test.dart`, 글자 130%)에서 "목표>" 가운데 − 목표 글 가운데 = 0.4px(2 미만이어야 통과).
- **"목표>" 뒤 간격 = 탭 간격** (2026-11-26 사용자 지시 "> 다음 공간을 탭 간격으로 넓혀라"): `fontSize × GoalTitleDisplay.labelTrailingGapRatio`(1.2, 목표 글 공백 약 4칸). 아이콘과 글자 사이는 그대로 `fontSize*0.4`.
- 아이콘·간격·"목표"·간격이 **한 묶음**(`headWidth` = 아이콘 + 0.4 간격 + 글자폭 + 탭 간격)으로 움직인다: `iconLeft = (박스폭 − 아이콘 − 간격 − 글자폭) × (1 − t)` → 🎯 보내기 전에도 "목표" 글자가 아이콘과 함께 **오른쪽 끝**에 보이고(글자 오른쪽 끝 = 박스 오른쪽 끝), 목표 입력 글은 `iconLeft + headWidth`에서 시작한다. 글자 폭은 `TextPainter`로 재고 바로 `dispose()`.
- 테스트(`top_bar_test`): 글자 = `목표>`, 글자 크기 = 목표 fontSize × textScale, 보내기 전 "목표>" 오른쪽 끝 = 박스 오른쪽 끝, 글자 왼쪽 > 아이콘 오른쪽, 간격 < 아이콘 폭. (예전 "아이콘 오른쪽 끝 = 박스 오른쪽 끝" 검사는 이 규칙으로 바뀜)
