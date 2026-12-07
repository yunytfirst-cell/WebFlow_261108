---
name: flow-display-modes
description: Flow 메인 화면 표시 모드(normal·infoBar·timeline·slim·trip)와 Trip 모드 비행기 창문·설정 '여행배경'(TripView 영상)을 만들거나 고칠 때 먼저 불러온다. lib/models/display_mode.dart, lib/widgets/modes/, trip_background_settings.dart, "모드", "Slim", "Trip", "비행기 창", "여행배경" 요청에 사용한다.
---

# Flow 표시 모드

## 모드 순서 (lib/models/display_mode.dart)
`normal → infoBar → timeline → slim → trip` 상단바 모드 버튼(`_toggleDisplayMode`)이 `values` 순서로 돈다.
새 모드는 enum **맨 뒤**에 넣고, main.dart의 `switch (_currentMode)`에 case를 꼭 넣는다(빠뜨리면 analyze 에러).

| 모드 | 화면 | 파일 |
|---|---|---|
| normal | 큰 시계 | normal_mode_view.dart |
| infoBar | 상단 정보바 | info_bar_mode_view.dart |
| timeline | 타임라인 | timeline_mode_view.dart |
| slim | 타이머 시작 60초 뒤부터 카운터 숫자 + 큰 원 버튼 + CLICK TO COUNT + 사운드·리셋. 그 전에는 normal 화면 | slim_mode_view.dart |
| trip | 가운데 **비행기 창문만**(v1.14.1부터 CLICK TO COUNT·사운드·리셋 없음). 창문 클릭 = 카운트 +1. 창문 폭 = min(가로×0.95, 세로×0.95×창 비율), 남는 공간을 비율대로 채움(`TripModeView.windowWidthFor`, 최대 폭 제한 없음) | trip_mode_view.dart, trip_window.dart |

main.dart에서 trip은 `switch` 앞에서 `TripModeView`로 먼저 돌려준다(switch의 `case DisplayMode.trip`은 normal과 같이 묶어 둔 자리 채우기).

## Trip 창문 규격 (v1.14.4, 사용자 사진에 최대한 맞춤 · Figma에서 먼저 디자인)
- **Figma 원본**: "Flow Trip 창문 액자" https://www.figma.com/design/0YExMqr0Zn4A9BzdV6QgMb (프레임 1:2, 517×625, 검정 배경). 액자를 바꿀 때는 Figma를 먼저 고치고 같은 값을 `TripWindow` 상수에 옮긴다.
- 전체 비율 `517/625`(사진 크기). 폭은 TripModeView가 정한다(아래 표).
- 레이어는 바깥에서 안쪽 순서다. W = 창 폭, H = 창 높이, 캡슐 모서리 = 짧은 변 × 0.48.
  1. **벽**: 모서리 W×0.08, 방사형 그라데이션 `#2E2821 → #1A1612(0.7) → #050403`. 가장자리가 거의 검정이라 검정 배경에 녹아든다.
  2. **바깥 테**: 위치 (W×0.045, H×0.01)에서 W×0.91 × H×0.98. 왼→오 그라데이션 `#4A433A → #2A251F → #141210`, 테두리 2px `#D9D0BF` 30%, 그림자 검정 70%(y 6, 흐림 24).
  3. **밝은 테두리**: 바깥 테에서 W×0.022 안쪽. 왼→오 그라데이션 `#ECE5D6 → #CFC7B7(0.3) → #8E8679(0.75) → #5E574D`(왼쪽에서 빛이 들어오는 느낌), 그림자 검정 55%(2,4, 흐림 14).
  4. **안쪽 턱**: 테두리에서 W×0.075 안쪽(위는 ×1.15). 왼→오 그라데이션 `#B7AE9E → #7C7468 → #3F3A33`.
  5. **유리**: 턱에서 W×0.012 안쪽. 영상이 없으면 위→아래 `#AFC0CA → #E9C9A6(0.55) → #F2C49A`. **안쪽 그림자**(검정 55%, (−3,4), sigma 7)는 `_InnerShadowPainter`가 그린다. Flutter BoxShadow에는 안쪽 그림자가 없어서, 유리 밖을 덮는 evenOdd 경로를 blur로 칠한다.
  6. **블라인드 홈**: W×0.32 × H×0.022, 테두리 위쪽 띠의 가운데. 위→아래 `#7D766B → #C9C1B2`, 테두리 `#3A352E` 60%. 맨 위에 그린다(Figma에서 테두리 뒤에 숨었던 실수가 있었음).
- 수치·색은 모두 `TripWindow`의 이름 붙은 상수(`shell*`, `bezel*`, `bevel*`, `glass*`, `slot*`, `sky*`, `wall*`)다.
- **앱 배경 = 완전 검정 `BackgroundEngine.appBackgroundColor`(#000000), 모든 모드**(v1.14.4 사용자 선택). v1.14.2의 'Trip 배경 = 벽 색 #2B2620'은 없앴다. 버튼 색은 테마 색 그대로다.
- 유리 안: 여행배경 영상 `BoxFit.cover`, **소리 없이 반복**. 영상이 없으면 하늘 그라데이션(`0xFFB9C6CC → 0xFFF0C6A0`).
- 수치는 모두 `TripWindow`의 이름 붙은 상수다.
- 다른 모니터로 옮기면 영상이 멈추는 문제 때문에 `reloadToken`이 바뀌면 재생기를 새로 만들어 보던 위치부터 잇는다(`flow-window`의 '멀티 모니터' 절).
- 영상 재생기는 **TripWindow가 직접 만들고 dispose**한다. main.dart의 PC배경 재생기와는 따로 있고, Trip 모드가 아니면 재생하지 않는다(실행 속도). 경로가 바뀌면 `didUpdateWidget`에서 다시 불러온다.

## 설정 '여행배경' (settings_dialog.dart)
- PC 배경 칸 바로 아래 `TripView 영상 (Trip 모드 창문 안)` 칸: `여행배경` 버튼(key `tripBgButton`, 비행기 아이콘) → 휴지통(경로 있을 때) → `여행배경 반영`. 아래에 `✈ 파일이름`.
- 파일 선택은 PC배경과 같은 `_pickMediaFile(확장자)`를 쓴다. 고른 파일은 앱 폴더 `bg_media`에 복사한다. 여행배경은 영상만 고른다(mp4·mov·avi·wmv·mkv).
- 반영하면 `onApply(newTripPath:)`가 호출되고, main.dart가 `_tripVideoPath`를 바꾼 뒤 `TripBackgroundSettings.save`로 저장한다.
- 저장 파일: 문서 폴더 `FlowSettings/trip_background.json` `{"videoPath": "..."}`. 없거나 깨졌으면 빈 값이다. 앱이 시작될 때 load한다.
- PC배경 경로(`_bgVideoPath`)는 지금도 저장하지 않는다(예전 그대로).
- `onApply`에 이름 붙은 인자를 추가하면 **테스트의 onApply 클로저(focus_mode_test.dart 등)에도 같은 인자를 넣어야** 컴파일된다.

## 모든 모드 공통 크기 (2026-12-07 사용자 지시, v1.14.1)
- **상부 표시부 2/3**: 상단 아이콘 줄, 목표·FINISH, Daily 박스를 포함한 TopBar 전체를 `ScaledArea`(lib/widgets/scaled_area.dart)로 `TopBar.displayScale = 2/3` 배율로 줄여 그린다. TopBar 안의 배치·상수·테스트는 그대로 둔다.
  - main.dart가 TopBar에 `maxWidth: 화면폭 / displayScale`을 넘긴다. 그래야 줄인 뒤 화면 폭을 꽉 채운다.
  - 본문 위 여백도 `× displayScale` 한다.
  - ScaledArea는 `SizedBox(폭, 높이×scale) > OverflowBox(폭/scale, 높이) > Transform.scale(topLeft)` 순서다. **OverflowBox가 Transform 바깥**이어야 오른쪽 아이콘(설정 등)이 눌린다. 안쪽에 두면 OverflowBox 크기 검사에 걸려 오른쪽 1/3이 안 눌린다.
- **하단 아이콘 1/2**: `SetGroup.sizeScale = 0.5`를 버튼 크기, 컨테이너 높이, 사이 간격에 곱한다.
- **버튼 = 반투명 유리(글래스) 효과** (v1.14.2, 모든 모드·모든 ClayButton): 버튼 색(평소 알파 220/255, 누르면 1.0) 위에 아래 효과를 넣는다. 수치는 모두 `_ClayButtonState`의 `glass*` 상수다.
  - 위→아래 그라데이션: 흰색 0.30(누르면 0.15) → 0.08 → 0을 `Color.alphaBlend`로 섞는다.
  - 흰 테두리: 알파 0.35, 두께 1.
  - 그림자: 검정 0.30, 아래로 3, 흐림 8. 누르면 없앤다.
  - 변경 이력: v1.14.1에서 "글레스적용 빼기"로 예전 클레이 번짐(하얀 번짐 그림자)을 없앴다. 그 뒤 사용자가 "모든 아이콘에 버튼 글래스 효과 추가"를 요청해 반투명 유리로 다시 넣었다. 예전 하얀 번짐은 쓰지 않는다.
  - 배경색과 같은 색 버튼(TRIP 모드 버튼, 격자 아이콘)도 유리 하이라이트 덕분에 모양이 보인다.
- 테스트에서 빈 `SizedBox`를 누르려면 GestureDetector에 `behavior: HitTestBehavior.opaque`를 줘야 한다(안 주면 눌리지 않아 테스트가 잘못 실패함).

## 테스트
`test/trip_mode_test.dart`에서 확인하는 것: 모드 마지막이 trip인지, 창문이 보이고 원(touch_app)이 없는지, 창문을 누르면 카운트되는지, 비율·확장자, 저장/불러오기, 설정 버튼과 반영.

## 사용자 요청 기록
- 2026-12-07: "Trip 모드 추가, Slim 모드의 원과 카운터 자리에 첨부 사진 같은 비행기 창, 설정에 TripView 영상 '여행배경' 버튼(PC배경과 같은 구조), 불러온 동영상을 창문 안에 보여줌" → v1.14.0. 하단 버튼·문구는 Slim과 똑같이 유지(사용자 선택).
- 2026-12-07 (2차, 사용자가 화면 캡처에 빨간 표시): "click to count, 창문 아이콘 2개 제거, 상부 표시부 2/3, 하단 아이콘 1/2, 창문 비율대로 크게" + 질문 답 "모든 모드에 적용, 글레스적용 빼기(=버튼 유리·빛 효과)" → v1.14.1.
- 2026-12-07 (3차): "창문 옆 컬러를 trip 배경으로, 모든 모드 모든 아이콘에 버튼 글래스 효과" + 질문 답 "반투명 유리, Trip에서만" → v1.14.2. 사용자 표기 '클레스·글레스' = 글래스(유리).
- 2026-12-07 (5차): "trip 액자를 피그마에서 디자인하고 첨부 사진처럼 그라데이션, 배경 완전 블랙" + 질문 답 "Figma 후 앱 적용, 검정은 모든 모드" → v1.14.4.
- 첨부 이미지는 첫 메시지에 안 붙고 다음 메시지로 올 수 있다. 없으면 먼저 말하고, 오면 그 모양에 맞춘다.
