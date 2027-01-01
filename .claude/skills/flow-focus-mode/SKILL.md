---
name: flow-focus-mode
description: Flow 앱의 집중모드(설정 스위치, 끝장 리스트 🎯 → 전체화면 안내 13장, 네온 물결 배경)를 만들거나 고칠 때 먼저 불러온다. lib/client/focus_mode/, lib/engine/focus_mode_settings.dart, focus_text_settings.dart, "집중모드", "초집중문장", "초집중 몰입", "전체화면 안내" 요청에 사용한다.
---

# Flow 집중모드

사용자 지시(2026-12-06, v1.11.0): 설정에 집중모드를 만들고, 켜져 있으면 끝장 리스트에서 🎯(메인 화면으로 보내기)를 누를 때 메인 화면이 **전체화면 집중모드**로 들어간다.

## 목표 원칙 (02.Project 공통, 사용자 지시 2026-12-10) — 원본 `C:\AppProject\02.Project\목표원칙.md`
- 목표: 사용자와 함께 앱·웹을 수익화해 **캐시** 확보 — ①정확한 고객 ②필요한 것·페인포인트 ③경쟁사 잠재고객·틈새 ④틈새 1등 앱 ⑤탁월한 마케팅.
- 찾기로 끝내지 않는다: 만들었을 때 효과를 **수치화**(고객 수·전환율·매출·비용·마진, 근거·가정 표시). **마진 50% 이상이 아니면 만들지 않는다.**
- **공통 규칙(Mother)**: 시작 전 `C:\AppProject\02.Project\Mother\.claude\skills\project-common\SKILL.md`를 읽고 따른다 — 저장 용량 관리(사진·영상·자료 1GB 넘으면 오래된 것부터 D:\AppProjectData\<프로젝트>로, 코드는 안 옮김: `용량정리.py` 실행) 등.


## 동작

1. 설정 창(`settings_dialog.dart`)의 스위치 `집중모드 (끝장 리스트 🎯 → 전체화면 안내)` (key `focusModeSwitch`, `_switchRow` 공용 줄 — 알람 스위치도 같은 함수). `onApply(newFocusMode:)` → main `_focusModeOn` + `FocusModeSettings.save`.
2. 저장: `문서/FlowSettings/focus_mode.json` = `{"enabled": true}`. 파일이 없거나 깨지면 꺼짐. 앱 시작 때 `FocusModeSettings.load()` (main initState). 테스트는 `FocusModeSettings.overrideDirectory`로 임시 폴더를 쓴다.
3. 시작: main `GoalListSidebar(onSelectGoal:)`에서 `_selectForMain` 뒤 `_focusModeOn && g.isNotEmpty && _selectedSubGoal == g`이면 `_startFocusMode()` (같은 🎯로 끈 경우·빈 값은 시작 안 함). **끝장 리스트만** — 알아차림 리스트 🎯는 시작하지 않는다(사용자 선택, 두 리스트 대칭의 예외).
4. `_startFocusMode`: `DesktopWindow.isFullScreen()`(lib/engine/desktop_window.dart)을 기억(`_wasFullScreenBeforeFocus`) → `setFullScreen(true)`, Stack 맨 위에 `Positioned.fill(FocusModeScreen)`.
5. `_endFocusMode` (마지막 글 다음 누름, 또는 Esc): 안내를 닫고 메인 `_focusNode`로 초점을 돌려주고, 시작 전 전체화면이 아니었으면 `setFullScreen(false)`.

## 화면 (`lib/client/focus_mode/focus_mode_screen.dart`)

- 글은 `lib/common/focus_mode_steps.dart`의 `focusModeSteps` 13장: X 제목 → 3 → 2 → 1 → Y 제목 → 4 → 3 → 2 → 1 → Z 제목 → 2 → 1 → 0. **X·Y·Z·번호는 화면에 보이지 않는다**(주석에만). 글만 정중앙, 흰 굵은 글 + 기본 색 네온 그림자.
- 사용자가 준 문장의 오타는 고쳐서 넣었다(사용자 승인): 노세요/노우세요→놓으세요, 풋시압→푸시업, 기지게을→기지개를, 체면→최면, 천천이→천천히. 긴 문장은 `\n`으로 줄을 나눈다.
- 넘김: 클릭·터치(GestureDetector opaque) / Enter·NumpadEnter. Esc = 끝. 다른 키는 handled로 막아 카운터 단축키가 메인으로 가지 않는다.
- **키는 `HardwareKeyboard.instance.addHandler`(전역)로 받는다** (v1.11.1, 사용자 지적 "Enter 누르면 마우스처럼 넘어가게"). 원인: `Focus(autofocus:)`는 끝장 리스트 입력칸에 이미 초점이 있으면 초점을 가져오지 않아 Enter가 안 먹었다. initState에서 addHandler + postFrame `requestFocus`(입력칸 커서 빼앗기), dispose에서 removeHandler. 처리기는 항상 true(모든 키를 막음). 테스트: "다른 입력칸에 초점이 있어도 엔터로 넘어간다".
- 배경 (v1.12.0 Figma A안 '깊은 바다' → v1.13.0 사용자 지시 "물결 무늬 추가, 더 빠르게, 클릭할 때마다 컬러 변경"): `_DeepSeaPainter`가 모두 그린다 — 테마 그라데이션(stops 0/0.55/1) + 흐린 빛 3개(`blobs` 화면 비율 위치·크기·불투명도, blur = 짧은 변×0.09, 떠다님 ±짧은 변×0.05) + 가운데 글 빛 원(12%) + **사인 물결 무늬 5줄**(`_paintWaves`: 높이 18%부터 16% 간격, 진폭 3.5%, 빛 번짐 폭 10·blur 12·14% + 가는 선 1.5·30%, 줄마다 방향 엇갈림) + 아래 큰 타원 물결선 3줄(14%→8%). `AnimationController` **6초** 반복(사용자 선택), `RepaintBoundary`로 글은 다시 그리지 않는다.
- 색: `focus_sea_theme.dart`의 `SeaTheme`(gradient 3, blobs 3, glow, line) 목록 `seaThemes` 7개 — 바다 파랑(A안 원래 색) → 청록 → 보라 → 남색 밤 → 에메랄드 → 자홍 → 노을 주황. **클릭·Enter로 넘길 때마다 배경 전체 테마가 바뀐다**(사용자 선택 '배경 전체 테마 색 변경'). `TweenAnimationBuilder<SeaTheme>` + `SeaThemeTween`(SeaTheme.lerp)으로 0.7초 부드럽게. 바탕 그라데이션 색은 모두 밝기(luminance) 0.05 미만(테스트). 글 #EAF6FF(`textColor`), 글 빛 = 테마 glow. 글은 `AnimatedSwitcher` 0.4초. `themeFor(step)`, `colorFor(step)` = 테마 glow.
- 글자 크기 = 화면 짧은 변 × 0.055 (22~72로 제한), 여백 = 짧은 변 × 0.08 (오토레이아웃).

## 테스트

`test/focus_mode_test.dart`: 13장·번호 없음, 클릭·엔터 넘김·마지막에 끝, Esc, 글마다 색 다름, 창 크기 3개 × 글자 크기 1.0/1.6 넘침 없음, 설정 파일 저장·읽기, 설정 스위치 → onApply. 반복 애니메이션이 있어 `pumpAndSettle` 대신 `pump(Duration)`을 쓴다(무한 대기 방지).

## 초집중문장 (v1.15.0, 2026-12-07 사용자 지시 "몰입 화면 글을 설정에서 고치고, 개별 저장 폴더의 텍스트를 읽어 보여 줘라")

- 파일: `문서/FlowSettings/초집중문장.txt` (다른 개별 설정 json과 같은 폴더). 형식: **빈 줄(공백만 있는 줄 포함) = 다음 장**, 한 장 안 줄바꿈은 화면에서도 줄바꿈. CRLF도 읽는다.
- 서비스 `lib/engine/focus_text_settings.dart` `FocusTextSettings`: `parse`/`format`, `loadText`(없으면 기본 13장으로 파일 생성), `loadSteps`(비었으면 `focusModeSteps`), `saveText`, `folder`/`file`, 테스트용 `overrideDirectory`.
- main `_startFocusMode`가 **시작할 때마다** `loadSteps()`로 새로 읽어 `_focusSteps` → `FocusModeScreen(steps:)`. 그래서 메모장으로 고친 내용도 다음 시작에 바로 반영된다.
- 설정창 섹션 "초집중문장 (집중모드 화면 글)" = `lib/client/settings/focus_text_dialog.dart`의 `FocusTextRow`: [문장 편집](key `focusTextEditButton`) → `FocusTextDialog`(여러 줄 입력, 장 수 표시, [기본 문장으로]/[취소]/[저장] key `focusTextSave`, 폭 = 화면 0.8 최대 560, 높이 0.55) / [폴더 열기] = `explorer`로 FlowSettings 폴더(없으면 파일 먼저 생성). 편집 방식은 사용자 선택('앱 편집창 + 폴더 열기').
- 테스트: `focus_mode_test.dart`의 '초집중문장' 2개(나누기·형식 왕복, 파일 생성·저장·빈 파일 → 기본).
- 빠른 방법·주의: 테스트에 `
`이 든 Dart 문자열을 bash heredoc + python으로 넣으면 실제 줄바꿈으로 바뀌어 깨진다 → Dart 테스트 문자열은 Edit 도구로 넣는다.

## 고칠 때

- 기본 글을 바꾸려면 `lib/common/focus_mode_steps.dart`만 고친다(13장 수가 바뀌면 테스트 숫자도). 사용자가 쓰는 글은 txt 파일이 우선이다.
- 속도·크기는 `FocusModeScreen`, 물결·빛 모양은 `_DeepSeaPainter`의 이름 붙은 상수만, 색은 `focus_sea_theme.dart`의 `seaThemes`만 바꾼다(테마를 더해도 gradient 3·blobs 3개를 지킨다).

## 배경 후보 3안 (2026-12-06 — A안 적용됨 v1.12.0, v1.13.0에서 물결·테마 색 추가. B·C는 후보로 남김)

- 조사 근거: 파랑 배경 = 차분·접근 동기, 창의 과제 향상(Mehta & Zhu 2009, Science) / 초록 자연 40초 보기 = 주의력 회복(Lee 2015, J. Environ. Psychol., 주의 회복 이론) / 어두운 바탕·낮은 채도·가운데 비네트 = 시선 분산 줄임.
- Figma 파일 "Flow 집중모드 배경 3안" (https://www.figma.com/design/wbFSsHy1vKx8q7ZYXtjFEP), 프레임 1600×900, 글꼴 Noto Sans KR Bold 64 + 같은 계열 색 글로우(drop shadow 28).
  - A 깊은 바다: 선형 #0B2147→#071A33→#030B18, 흐린 원(#1E6FB8·#13A3B8·#3A5BD9, blur 160~200), 아래 큰 타원 물결선 3줄(#7FD8FF 10%→5%). 글 #EAF6FF, 글로우 #4FC3F7.
  - B 새벽 숲: 선형 #0F2A22→#06130E, 위쪽 빛 #D8F5C8 22% blur 180, 언덕 타원 3겹(#1E4D3A·#163E2F·#0E2E22) + 삼각 나무 14개 #0A2219. 글 #F0FAF2, 글로우 #8BE0A4.
  - C 스포트라이트: #0B0A09 + 가운데 원형 그라데이션 #4A3218→투명, 링 560(#FFB74D 22%)·720(8%), 가장자리 비네트 검정 75%. 글 #FFF4E3, 글로우 #FFB74D. 링은 숨 고르기(천천히 커졌다 작아짐) 애니메이션 후보.
- 이미지: `docs/focus_backgrounds/A_deep_sea.png`, `B_dawn_forest.png`, `C_spotlight.png` (get_screenshot URL을 curl로 받음).
- 빠른 방법: Figma 새 파일 → `use_figma` 한 번에 3프레임(가로 auto-layout 래퍼) → 프레임별 `get_screenshot` 3개 병렬 → curl 저장 → Read로 확인. 약 5분.
