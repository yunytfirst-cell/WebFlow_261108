---
name: flow-list-sidebars
description: Flow 앱의 "성공의 열쇠(끝장 리스트, GoalListSidebar)"와 "알아차림 리스트(AwarenessListSidebar)"의 규격·스타일·규칙. 두 사이드바, 리스트 txt 파일 형식, 실행 카운터(오늘 실행/누적), 저장·불러오기·새로만들기·폴더관리, list_file_service.dart, run_counter_service.dart, run_counter_panel.dart, main.dart의 사이드바 상태를 만들거나 고치기 전에 반드시 먼저 불러온다.
---

# 성공의 열쇠 / 알아차림 리스트 규격

이 문서만 보고 처음부터 다시 만들어도 현재 코드와 **같은 결과**가 나와야 한다.
코드와 이 문서가 다르면 문서를 고치지 말고 먼저 사용자에게 어느 쪽이 맞는지 확인한다.

## 목표 원칙 (02.Project 공통, 사용자 지시 2026-12-10) — 원본 `C:\AppProject\02.Project\목표원칙.md`
- 목표: 사용자와 함께 앱·웹을 수익화해 **캐시** 확보 — ①정확한 고객 ②필요한 것·페인포인트 ③경쟁사 잠재고객·틈새 ④틈새 1등 앱 ⑤탁월한 마케팅.
- 찾기로 끝내지 않는다: 만들었을 때 효과를 **수치화**(고객 수·전환율·매출·비용·마진, 근거·가정 표시). **마진 50% 이상이 아니면 만들지 않는다.**
- **공통 규칙(Mother)**: 시작 전 `C:\AppProject\02.Project\Mother\.claude\skills\project-common\SKILL.md`를 읽고 따른다 — 저장 용량 관리(사진·영상·자료 1GB 넘으면 오래된 것부터 D:\AppProjectData\<프로젝트>로, 코드는 안 옮김: `용량정리.py` 실행) 등.


## 0. 작업 절차 (최우선, 매번 자동으로)

1. **시작 전 점검**: 이 문서를 읽고, 아래 "핵심 규칙"을 바꾸는 요청인지 확인한다. 바꾸는 요청이면 어떤 규칙이 바뀌는지 사용자에게 한 줄로 알린다.
2. **작업**: 규칙과 스타일(§6)을 지킨다.
3. **종료 후 검토**: 아래를 실행하고 결과를 그대로 보고한다.
   ```
   flutter analyze lib test
   flutter test
   ```
   기존 경고(main.dart의 `curly_braces_in_flow_control_structures`)만 남아야 한다(8개. goal_title_display.dart의 `viewportHeight` 경고는 2026-11-24에 없어짐).
4. **저장**: 규칙·규격이 바뀌었으면 이 문서를 갱신하고, `reference/` 사본을 lib의 현재 파일로 다시 복사한다.
   ```
   cp lib/services/list_file_service.dart lib/services/run_counter_service.dart lib/widgets/run_counter_panel.dart lib/services/item_text_style.dart lib/services/list_period.dart lib/widgets/counter_box.dart lib/widgets/target_name_field.dart .claude/skills/flow-list-sidebars/reference/
   ```
   Stop 훅(`.claude/hooks/list-sidebar-guard.sh`)이 테스트 실패, 사본 불일치, 문서 미갱신을 자동으로 잡는다.

## 1. 핵심 규칙: 두 리스트는 구조만 같은 별개 기능

**코드 구조 (2026-11-25 사용자 지시 "모듈화·코드 크기·실행 속도 최적화로 다시 만들되 결과는 완전히 동일")**: 두 사이드바 본체는 공용 파일 `lib/widgets/list_sidebar.dart` 하나다 — `ListSidebarItem`(항목), `ListSidebarSpec`(리스트마다 다른 값, `ListSidebarSpec.goal`·`.awareness` 상수), `ListSidebar<T extends ListSidebarItem>`(StatefulWidget 본체). `goal_list_sidebar.dart`·`awareness_list_sidebar.dart`는 바깥 이름(`GoalListSidebar`·`GoalItem`·`AwarenessListSidebar`·`AwarenessItem`)과 생성자를 그대로 둔 **얇은 StatelessWidget**으로, spec과 `newItem: GoalItem.new` 등만 넘긴다(🎯는 `onSelectItem`이 있을 때만 생김 = 끝장만). 예전에는 거의 같은 코드가 두 파일에 약 1,000줄씩 복사되어 있었다(이름만 바꾸면 937줄 같음). 합친 뒤 lib 코드 약 800줄 감소. 상태(항목·카운터·열린 파일·불러온 폴더)는 위젯 인스턴스마다 따로라 아래 "절대 공유하지 않는 것"은 그대로 지켜진다.
- `ListSidebarSpec` 값: kind, titleHint, itemHint, defaultFileName, logName(오류 로그), accent(끝장 blueAccent / 알아차림 orangeAccent — 제목 글자·항목 그라데이션·순번 입력칸·접기 박스), selectAccent(선택 항목 테두리, **두 리스트가 서로의 accent**: 끝장 orangeAccent / 알아차림 blueAccent — v1.17.0 사용자 지시 "끝장 선택 항목은 알아차림 선택 스타일로, 알아차림은 끝장 스타일로", 선택 "테두리만 교환"; v1.18.4 사용자 지시 "선택된 리스트 배경은 선택된 외곽 테두리 컬러로 투명 배경" → **선택 항목만** 바탕 그라데이션 두 색 = `selectAccent` × `ListSidebarSpec.selectFillAlpha` 0.18, 나머지 항목은 예전 그라데이션), panelAlpha(끝장 **220** / 알아차림 200), dockRight(끝장 true: 오른쪽에 붙고 왼쪽 가장자리 드래그·닫기 X는 오른쪽 끝 / 알아차림 false: 반대).
- 부모 알림은 두 리스트가 같은 묶음을 부른다(합칠 때 정리, 화면 결과 동일): 새로만들기 = onRunRecordsChanged·onFilePathChanged(null)·onTitleChanged('')·onItemsChanged·onSelectItem?('') / 저장 후 onFilePathChanged·onItemsChanged / 불러오기 setState 안 onFilePathChanged·onItemsChanged, 뒤에 onLoadDirectoryChanged·onRunRecordsChanged·onSelectItem?('') / 항목 추가 onItemsChanged / 삭제 onItemsChanged·onDeleteItem?('deleted'). main의 onGoalsChanged·onItemsChanged는 대입만 해서 더 불러도 화면이 같다.

| 항목 | 성공의 열쇠 (끝장 리스트) | 알아차림 리스트 |
|---|---|---|
| 위젯 | `GoalListSidebar` (`lib/widgets/goal_list_sidebar.dart`) | `AwarenessListSidebar` (`lib/widgets/awareness_list_sidebar.dart`) |
| `ListFileKind` | `goal` | `awareness` |
| 기본 폴더 | `문서\FlowSchedules` | `문서\FlowAwareness` |
| 제목 줄 | `[PJT]: 제목` | `[AWARE]: 제목` |
| 항목 블록 | `[GOAL:n]` … `[END_GOAL]` | `[AWARE_ITEM:n]` … `[END_AWARE_ITEM]` |
| 실행 카운터 줄 | `[RUN] 2026-11-12: 3` | `[AWARE_RUN] 2026-11-12: 3` |
| 목표 글 줄 (기간 줄 다음, 같은 접두어) | `[TARGET_NAME] 쇼츠 업로드` | 같음 |
| 목표수량 줄 (기간 줄 다음, 둘 다 같은 접두어) | `[TARGET] 30` | 같음 |
| 카운터 날짜 줄 (목표수량 줄 다음, 같은 접두어) | `[COUNT_DATE] 2026-11-30 ~ 2026-11-28` (실행 ~ 목표) | 같음 |
| 기간 줄 (제목 줄 다음, 둘 다 같은 접두어) | `[PERIOD] 2026-11-29 ~ 2026-12-31` | 같음 |
| main.dart 기간 | `_sidebarPeriod` | `_awarenessPeriod` |
| main.dart 카운터 | `_sidebarRunRecords` | `_awarenessRunRecords` |
| main.dart 열린 파일 | `_sidebarFilePath` | `_awarenessFilePath` |
| main.dart 불러온 폴더 | `_goalLoadDirectory` | `_awarenessLoadDirectory` |
| 사이드바 위치 | 화면 오른쪽 (`right: 0`), 왼쪽 가장자리 드래그 | 화면 왼쪽 (`left: 0`), 오른쪽 가장자리 드래그 |
| 제목칸 힌트 | `오늘의 스케줄` | `오늘의 알아차림` |
| 항목 입력칸 힌트 | `할 일 입력...` | `내용 입력...` |
| 빈 파일명 기본값 | `미정_스케줄` | `미정_알아차림` |
| 항목 전송 | 🎯로 메인 화면 TopBar 목표 칸에 전송 (`onSelectGoal`) | 🎯로 **같은 목표 칸**에 전송 (`onSelectItem`, 2026-11-26 사용자 지시 "끝장 리스트와 동일하게") |

절대 공유하지 않는 것: 실행 카운터 Map, 열린 파일 경로, 불러온 폴더, 저장 폴더, 카운터 줄 접두어.
폴더 병합/복사 코드(예전 `sharedDirectory`, `importLegacyAwarenessFiles`)를 다시 만들지 않는다.

## 2. 저장·불러오기·새로만들기·폴더관리

각 사이드바의 작업 폴더 `_localPath` = `widget.loadDirectory`(존재할 때) → 없으면 `ListFileService.directoryFor(kind)`.

- **불러오기**: `FilePicker.platform.pickFiles(initialDirectory: ListFileService.pickerInitialDirectory(path), type: FileType.custom, allowedExtensions: ['txt'])`. 어떤 폴더의 txt든 열 수 있다. 열면 `ListFileService.parse(내용, kind: 자기 kind)`로 읽고, 카운터 Map을 `clear()` 후 `addAll`, `_currentFilePath`와 `onFilePathChanged`를 갱신하고, **`onLoadDirectoryChanged(file.parent.path)`**로 자기 리스트의 불러온 폴더만 기록한다.
- **저장** (2026-11-21 사용자 지시 "오늘의 할일 제목이 기존 파일 이름과 다르면 제목으로 새 파일, 기존 파일은 유지", 두 리스트 동일): `File(ListFileService.saveTargetPath(currentFilePath: _currentFilePath, directory: path, fileName: _safeFileName(제목).fileName))`. `ListFileService.serialize(kind: 자기 kind, …)`.
  - 열린 파일이 없으면 작업 폴더에 `'$path/$fileName'`으로 만든다.
  - 열린 파일 이름이 제목 파일명과 같으면(대소문자 무시, `제목 (n).txt`도 같은 제목) 그 파일에 덮어쓴다.
  - 제목이 다르면 **열린 파일과 같은 폴더**에 제목 이름으로 새 파일을 만들고 기존 파일은 건드리지 않는다. 저장 뒤 `_currentFilePath`는 새 파일이 된다.
  - 새로 만들 이름의 파일이 이미 있으면 덮어쓰지 않고 `제목 (2).txt`, `제목 (3).txt` …로 만든다(열린 파일이 없을 때도 같음).
  - 새 파일로 저장했으면 저장 완료 대화상자 끝에 `제목이 바뀌어 새 파일로 저장했습니다.
기존 파일은 그대로 있습니다:
<기존 경로>`를 붙인다(`_showSaveSuccessDialog(keptPath:)`).
- **새로만들기(`_clearAll`)**: 제목·항목·카운터·열린 파일 경로만 비운다. 불러온 폴더는 지우지 않는다. 그래서 그 뒤 저장은 그 리스트가 마지막으로 불러온 폴더(없으면 기본 폴더)에 새 파일로 된다.
- **폴더관리**: 열린 파일이 있으면 그 폴더, 없으면 `_localPath`를 `explorer.exe`로 연다.
- 파일명 규칙(`_safeFileName`): 금지문자 `<>:"/\|?*`와 제어문자는 ` x`로, 끝의 점·공백도 ` x`로 바꾸고, `.txt` 중복 제거, Windows 예약어(con, prn, aux, nul, com1-9, lpt1-9)나 빈 이름이면 §1의 기본 파일명으로 한다. 바뀐 문자는 저장 성공 대화상자에 알린다.

### Windows 파일 선택창 주의

file_picker 8.3.7의 Windows `pickFiles`는 `GetOpenFileNameW`를 쓴다. 시작 폴더 문자열이 앱이 처음 넘긴 값과 같으면 Windows가 그것을 무시하고 **앱 전체에서 마지막으로 연 폴더**를 보여준다. 그러면 다른 리스트에서 연 폴더가 나타나므로, 시작 폴더는 반드시 `ListFileService.pickerInitialDirectory()`(구분자 정규화 + 끝에 구분자)를 거쳐 넘긴다.

### 바깥 내용으로 리스트 파일 만들기 (2026-11-26 사용자 지시 "엑셀 단하나 시트를 '나는 ~이다!'로 정리해 알아차림 폴더에 '단하나' 파일로")

- 저장 폴더: 이 PC의 문서 폴더는 OneDrive라서 알아차림 = `C:\Users\yunyt\OneDrive\문서\FlowAwareness`, 끝장 = `…\OneDrive\문서\FlowSchedules`(`getApplicationDocumentsDirectory`). 같은 이름 파일이 있으면 덮어쓰기 전에 확인한다.
- 형식: `ListFileService.serialize`와 같다 — `[AWARE]: 제목` → 항목마다 `[AWARE_ITEM:n]` / 글 / `[END_AWARE_ITEM]`(카운터 줄은 없어도 됨), UTF-8, 줄바꿈 LF. python으로 만든 뒤 **앱의 `ListFileService.parse`로 읽히는지** 임시 테스트(`test/zz_tmp_…_test.dart`, 확인 후 삭제)로 검사한다.
- 엑셀이 열려 있으면 파일이 잠겨 openpyxl로 열 수 없다(PermissionError) → 복사본으로 읽는다. 쓰기는 Windows PowerShell 5(`powershell.exe` — pwsh 7에는 `Marshal.GetActiveObject`가 없음)로 실행 중인 Excel COM을 쓴다: `$wb.Saved`가 True일 때만 진행 → `SaveCopyAs(백업)` → 시트 `UsedRange.Clear()` → 2차원 배열로 한 번에 `Value2` → `Save()`. OneDrive 파일은 `$wb.FullName`이 https 주소라 `Join-Path`가 실패하므로 백업 경로는 PC 경로를 직접 쓴다. 한글이 든 .ps1은 UTF-8 **BOM**으로 저장한다. 긴 한국어·경로 문자열을 bash heredoc 안 python에 넣으면 `\U`·`\\`가 깨지므로 Write 도구로 .py 파일을 만든다.
- 정리 규칙(단하나): 위가 가장 높은 순위 → 겹치는 문장은 **처음 나온 위치**에 합친다. 모든 줄 `나는 … 이다!`(동사 문장은 `…하는 사람이다!`), 맞춤법은 고치고 URL·제목 줄(예: "성공한 사람들")은 빼거나 내용에 합친다. 결과: 원본 593행 → 178문장(엑셀 A=순위, B=문장). 원본 백업 `2026년_1조1H_Top Priority_단하나정리전_백업_20261126.xlsx`.

## 3. 상태 소유 (main.dart `_MainAreaState`)

```dart
final Map<String, int> _sidebarRunRecords = {}; // 끝장 리스트 실행 카운터 기록
final Map<String, int> _awarenessRunRecords = {}; // 알아차림 리스트 실행 카운터 기록 (끝장 리스트와 별개)
String _awarenessTitle = "";
String? _awarenessFilePath;
// 불러오기 폴더는 리스트별로 따로 기억한다 (서로 공유하지 않음)
String? _goalLoadDirectory;
String? _awarenessLoadDirectory;
```

`_buildGoalSidebar()`는 `runRecords: _sidebarRunRecords`, `loadDirectory: _goalLoadDirectory`, `onLoadDirectoryChanged: (v) => _goalLoadDirectory = v`를,
`_buildAwarenessSidebar()`는 `runRecords: _awarenessRunRecords`, `loadDirectory: _awarenessLoadDirectory`, `onLoadDirectoryChanged: (v) => _awarenessLoadDirectory = v`를 넘긴다.
두 사이드바 모두 `onRunRecordsChanged: () => setState(() {})`, `Positioned`에 고정 `ValueKey('goalSidebar')` / `ValueKey('awarenessSidebar')`, `onBringToFront`로 `_awarenessSidebarOnTop`을 토글한다.
상태는 앱 실행 중에만 유지된다(사이드바를 닫았다 열어도 유지, 앱 재시작 시 초기화).

사이드바 위젯 생성자에 추가되는 필드(두 위젯 동일):
```dart
/// 이 리스트에서 마지막으로 불러온 폴더 (다른 리스트와 공유하지 않음)
final String? loadDirectory;
final Function(String?) onLoadDirectoryChanged;
```
생성자 맨 앞에 `this.loadDirectory, required this.onLoadDirectoryChanged,`.

## 4. 서비스 파일 (정본 사본: `reference/`)

- `reference/list_file_service.dart`: `ListFileKind`(titleMarker, itemMarker, runLinePrefix, directoryName), `ListFileData`, `ListFileService.directoryFor / pickerInitialDirectory / saveTargetPath / serialize / parse`.
  - `serialize`: 제목 줄 → 카운터 줄들(날짜순, 0회 제외) → 항목 블록들.
  - `parse(content, kind:)`: 항목 블록과 예전 형식(`1. 항목`)을 모두 읽는다. 제목 줄은 `[PJT]`, `[AWARE]` 둘 다 인정한다. 자기 `runLinePrefix` 카운터 줄만 기록하고, 다른 리스트의 카운터 줄(`RunCounterService.isRunLine`)은 버린다(항목 텍스트로도 넣지 않음).
- `reference/run_counter_service.dart`: `defaultLinePrefix = '[RUN] '`, `maxCount = 99`, 줄 정규식 `^(\[[A-Z_]+\] )(\d{4}-\d{2}-\d{2}): (\d+)\s*$`, `todayKey`(yyyy-MM-dd), `isRunLine`, `parseLine(line, linePrefix:)`, `toLines(records, linePrefix:)`, `total`.
- `reference/run_counter_panel.dart` (2026-11-26 사용자 지시 "누적 외 박스 외곽으로 빼서 `실행` `과거 날짜` `누적+숫자`, 저장 누르면 날짜를 오늘로", 두 리스트 동일): 고정 크기 작은 박스(패딩 가로 8 세로 2, white 12 채움, white12 테두리, 모서리 10). **한 줄** `실행`(white70 13) → 8 → 저장 날짜 `MM.dd`(`RunCounterService.shortDate`, 흰색 13 굵게, 고정폭 숫자; `savedDate`가 null이면 날짜와 뒤 간격 없음) → 8 → `누적 N`(배지 박스 없음: `누적 ` 흰색 13 굵게, 숫자 amberAccent 17 w900) → 4 → 화살표 **세로 Column**(↑ amberAccent 툴팁 `오늘 실행 횟수 늘리기`, ↓ white54 `줄이기`). 예전(1.6.x)에는 `누적 N`을 amber 배지 박스(패딩 8/2, 모서리 8)가 감쌌다.
  - **카운터 날짜는 숫자가 바뀌고 저장했을 때만 바뀐다** (2026-11-30 사용자 지시 "실행 누적과 목표수량의 변화가 없으면 날짜를 수정하지 말아라. 수량 변화가 있을 경우 저장을 누르면 날짜가 변한다", 사용자 선택 "날짜는 따로", 두 리스트 동일. 원인: 예전에는 파일 수정 시각을 날짜로 보여 글만 고쳐 저장해도 두 날짜가 오늘이 됐음): 실행 날짜 = `ListPeriod.runDate`, 목표수량 날짜 = `targetDate`. 마지막 저장·불러오기 때 숫자(`_savedRun` 누적 합계, `_savedTarget`)와 비교해 **다른 쪽만** 오늘. 올렸다 내려 같으면 그대로, ↑↓만 누르고 저장 전에는 그대로. 다른 이름 새 파일 저장도 같은 규칙, 새 리스트 첫 저장(숫자 변화 없음)은 날짜 없음.
    - 흐름: 저장 = `toSave(runTotal, now)` 사본을 serialize → 쓰기 **성공 뒤** `markSaved(사본)`(실패하면 날짜 그대로, 저장 중 바꾼 값은 지킴). 불러오기 = `setFrom` 뒤 `startTracking(runTotal, fileDate: lastModified)`. initState는 파일이 있고 `datesKnown`이 아닐 때만(닫았다 열어도 비교 기준이 main의 period에 남아야 함). 새로만들기 = `clear()`.
    - 파일 줄 `[COUNT_DATE] 실행날짜 ~ 목표날짜`(`[TARGET]` 다음, `datesKnown`이면 두 날짜가 비어도 씀 — 안 쓰면 다음에 파일 저장 날짜로 되돌아감). 줄 없는 예전 파일은 두 날짜 = 파일 수정 시각으로 시작하고 저장하면 줄이 생긴다. 읽기는 `ListPeriod.readLine`(PERIOD·TARGET·COUNT_DATE 공용). 1.9.0 이하 앱은 이 줄을 항목 글로 본다.
    - 접기·펼치기 파일 쓰기(`_setCollapsed`)는 지금도 수정 시각을 `setLastModified`로 되돌린다(예전 파일의 시작 날짜가 바뀌지 않게).
    - 방법 검토: A. ListPeriod에 날짜·기준 숫자 + 파일 줄 / B. 파일 수정 시각을 되돌림(두 날짜를 따로 못 가짐) → A.
  - 테스트: `fold_persist_test.dart`가 두 리스트 모두 실제 파일로 "열기 → `11.20` 보임 → 접기/펼치기 뒤에도 수정 시각 그대로 → 글만 저장(목표 글 포함)·목표 글 파일별 유지·올렸다 내림은 날짜 그대로 → 목표수량만 바꿔 저장하면 그 날짜만 오늘 → 다시 열어도 유지 → 실행 바꿔 저장"를 검사, `run_counter_service_test.dart`가 `shortDate` 형식을 검사.
  - **화살표 멈춤** (2026-11-26 사용자 지시 "리스트 내용이 없거나 불러온 파일이 없으면 실적 누적 상·하 동작시키지 말 것", 두 리스트 동일): `RunCounterPanel(enabled:)`(기본 true). `ListSidebar._runCounterEnabled` = `_currentFilePath != null` **그리고** `_hasContent`(제목 또는 항목 글 중 공백 아닌 것이 하나라도). 멈추면 `_changeRunCount`가 바로 끝나고, InkWell onTap null, 아이콘 색 alpha `CounterBox.disabledOpacity`(0.3), 두 화살표 툴팁 모두 `CounterBox.disabledTooltip`(`리스트 파일을 불러오거나 저장한 뒤 쓸 수 있습니다`). 새 리스트는 저장하면(파일이 생기면) 켜진다. 항목 입력은 이미 setState하고, 제목은 리스너에서 `_hasContent`가 바뀔 때만 setState한다(`_lastHasContent`). 방법 검토: A. enabled 값으로 화살표 흐림·멈춤 / B. 콜백에서 값 되돌리기 → A. 테스트: `goal_list_sidebar_test` '두 리스트: 내용이나 파일이 없으면 실행 화살표가 멈춘다'(임시 파일 `tempListFile()`), 위치 검사 테스트는 파일이 없으므로 `find.byTooltip(disabledTooltip).first/.last`로 화살표를 찾는다.
  - 화살표는 `IconButton`이 아니라 `Tooltip`+`InkWell(모서리 4)`+`SizedBox(28×18)`+아이콘 20. 이유: IconButton은 최소 터치 크기 48로 늘어나 박스가 높아진다.
  - 오늘 횟수 숫자와 `오늘 실행` 글자는 **화면에 보이지 않는다**("'오늘 실행 1' 삭제하고 '실행' 글자로 변경"). 화살표는 오늘 횟수(0~99)를 바꾸고 결과는 누적 숫자로 보인다. 파일의 `[RUN] 날짜: n` 기록은 그대로.
  - 위젯 안에 LayoutBuilder·margin·FittedBox가 없다. 폭 맞춤은 부모(기간 박스 윗칸)의 FittedBox가 한다. 전달받은 Map만 수정한다.

- `reference/item_text_style.dart` (2026-11-25): 글자 서식 한 벌 `ItemTextStyle`(color RGB|null=흰색, sizeScale, bold, italic, underline, strike), `plain`, `palette`(E6B422 노랑·5CB85C 초록·E88AC4 분홍·A97FE0 보라·5BC0EB 하늘·9E9E9E 회색), `sizeSteps` 0.85/1.0/1.2/1.5와 `stepSize(현재, ±1)`, `apply(base)`, `toAttrs()`/`parseAttrs()`, 예전 `toLine()`/`parseLine()`(`[STYLE]`). 글자 구간 `StyleSpan(start, end, style)`(`[SPAN] s-e attrs`), `spansFromCharStyles`(같은 서식 이어진 구간, 기본 서식 제외)·`charStylesFromSpans`.
  - 파일 형식 (2026-11-25 사용자 지시 "글자 전체가 아니라 선택된 글자만"): 항목 블록 머리 다음(`[FOLDED]` 다음) 줄들에 `[SPAN] 2-4 color=E6B422;size=1.2;bold;italic;underline;strike` (Dart 문자열 위치, 끝 미포함)를 구간마다 한 줄. 서식 없는 항목은 줄이 없다. 예전 `[STYLE] …`(v1.4.0~1.4.1, 항목 전체)은 `StyleSpan(0, 글 길이)`로 읽는다. 항목 글 앞 공백을 잘라 읽으므로 잘린 만큼 구간을 당긴다. `ListFileData.spans`(List<List<StyleSpan>>), `serialize(spans:)`, `applyFoldState`는 디스크 구간을 그대로 보존한다.

처음부터 만들 때는 이 네 파일을 사본 그대로 쓴다.

## 5. 사이드바 화면 규격 (두 위젯 공통)

- **오토 레이아웃 크기** (2026-11-24 사용자 지시 "슬라이드 안의 텍스트 및 아이콘 오토레이아웃, 글자 작아짐, 불러온 리스트 박스 글자도 작아짐", 두 리스트 동일): 상태 필드 `double _uiScale`와 `_sz(base) => base * _uiScale`. build에서 `currentWidth`를 구한 직후 `_uiScale = (currentWidth / 480).clamp(0.7, 1.0)`. `_sz`를 쓰는 곳: 제목 입력칸 글자·힌트, 동작 버튼(아이콘 14·글자 12·패딩 12/8), 순번 원(radius 12·글자 12)·순번 입력칸(폭 40·글자 12), **항목 글자 14**(`_buildItemText`의 textStyle — 한 줄 넘는지 계산도 같은 크기라 접기 판단이 맞음), 접기 박스(24×20·아이콘 18), 도구 줄 `_iconBtn` 아이콘 18. 실행 박스는 기간 박스 윗칸의 FittedBox가 맞춘다. 기본 폭(화면 1280의 48% = 614)에서는 예전 크기 그대로.
- 기본 폭 화면의 48% (`_widthRatio = 0.48`), 최소 160(화면이 좁으면 기본 폭), 최대 화면 전체. 가장자리 15px 드래그 영역(`ListSidebar.edgeDragWidth`, `SystemMouseCursors.resizeLeftRight`)으로 폭 조절.
  - **스크롤바는 드래그 영역의 반대편 가장자리** (2026-11-28 사용자 지시 "알아차림 스크롤바를 좌측으로" → v1.7.6에서 목록에 오른쪽 여백 15px만 줬다가 다시 "스크롤바도 같은 왼쪽 끝으로 이동" 지적 → v1.7.8에서 바꿈): 끝장 = 스크롤바 오른쪽 / 드래그 왼쪽, 알아차림 = 스크롤바 **왼쪽** / 드래그 오른쪽. 구현: `ScrollConfiguration(behavior: copyWith(scrollbars: false))` → `Directionality(dockRight ? ltr : rtl)` → `Scrollbar(controller: _listScroll)` → `Directionality(ltr)` → `ListView.builder(controller: _listScroll)`. 세로 스크롤바는 위쪽 글 방향이 rtl이면 왼쪽에 붙는다. 목록은 다시 ltr로 감싸서 항목 배치는 그대로다. `_listScroll`은 dispose에서 해제. 여백으로 스크롤바만 비켜 두는 방법은 쓰지 않는다(사용자가 원한 건 "좌측 끝"). 점검 테스트: `test/auto_layout_test.dart` 두 리스트 사이드바(Scrollbar 2개, 위 글 방향으로 왼/오른쪽 판정, 드래그 `resizeLeftRight` 영역과 겹치지 않음, 왼쪽·오른쪽 하나씩).
  - 교훈: "현재 위치에서 좌측으로 이동"은 **반대쪽 끝으로 옮기라**는 뜻이었다. 위치 이동 지시가 애매하면 "어디에서 어디로"를 답변 첫 줄에 적고 진행한다.
- 바탕 `Colors.black.withAlpha(spec.panelAlpha)` (끝장 220, 알아차림 200 — 예전 코드 값 그대로), 안쪽 경계선 `Colors.white12` 1.5.
- **배치 (2026-11-30 사용자 지시, 그림으로 위치 이동, v1.10.1, 두 리스트 동일. 아래의 예전 자리 설명보다 이것이 우선)**:
  1. X 줄(좌우 10) `Row`: X는 화면 바깥쪽 끝(끝장 오른쪽 / 알아차림 왼쪽), `Expanded(Wrap(동작 버튼 4개, 간격 8, 가운데))`, 반대쪽 빈칸 `closeBalance`(사이드바 폭 480 이상이면 48 = X 폭이라 버튼이 정가운데, 좁으면 0).
  2. 기간 박스: 윗칸 `headerTrailing`은 `RunCounterPanel` **하나만**(문구 → 실행 누적).
  3. 제목 줄(`fromLTRB(15, 10, 15, 0)`) `Row`: `Expanded(제목 TextField)` → 8 → 목표 `CounterBox`(`FittedBox` scaleDown, 최대 안쪽 폭 × `_targetMaxRatio` 0.48) → 8 → 서식 툴박스(최대 `min(160*_uiScale, 안쪽 폭 × 0.25)`). 최대 폭만 정해 툴박스가 닫혀 있으면 남는 자리는 제목이 쓴다. 긴 제목·툴박스를 연 때는 제목이 여러 줄이 된다.
  - 방법 검토: A. list_sidebar.dart 안에서 블록 이동 + 폭 상한 비율 / B. 제목·목표 줄 위젯을 새 파일로 → A. 테스트: `goal_list_sidebar_test` 'X 줄에 동작 버튼…', `auto_layout_test`에 `TargetNameField` 창 안 검사.
  - 그림으로 위치를 바꾸라는 요청에서 "먼저 배치 이미지"를 원하면 PIL로 두 리스트 목업 PNG를 그려 `explorer.exe`로 열고(답변에 경로·그림 링크) AskUserQuestion으로 확인받은 뒤 코드를 고친다.
  - 값이 채워진 실제 그림: `identity_snapshot_test.dart`를 `integration_test/zz_tmp_test.dart`로 복사해 `initialFilePath: null`을 파일 있는 값과 `period: ListPeriod()..…`로 바꿔 찍고 지운다.
- 위에서부터: X·동작 버튼 줄 → **기간 박스** → 제목(accent, 굵게)·목표·서식 줄 → `SizedBox(6)` → `Divider(white24, indent 20)` → 항목 `ListView`.
- **기간 박스** (2026-11-29 사용자 지시 "첨부 그림의 '실행 : 90% 계획: 10%' + 시작날짜·남은일수·끝나는 날짜 박스를 제목 줄과 제목 입력칸(예: 1.쇼츠비즈니스) 사이에, 두 리스트에", 사용자 선택: 문구 고정, 시작·끝 달력 선택·남은일수 자동, 파일 저장): `lib/widgets/list_period_box.dart` `ListPeriodBox(period, accent, onChanged, scale: _uiScale, today:)` StatelessWidget, 자리 `Padding(fromLTRB(15, 10, 15, 0))`. 모양: 테두리 accent 1.5·모서리 14 → 윗칸(accent alpha 0.35→0.6 가로 그라데이션, 아래 accent 1.5 선, 세로 패딩 4) `headerText` = `실행 : 90%    계획 : 10%`(흰색 15 w600, FittedBox) → 아랫칸(패딩 8) Row 3칸(Expanded, 간격 8): 라벨 `시작날짜`·`남은일수`·`끝나는 날짜`(흰색 12 굵게) + 4 + 값 칸(높이 26, white 0.1 채움, 모서리 4, 흰색 12 고정폭 숫자). 크기는 모두 `× scale`. 시작·끝 값 칸은 `InkWell`: 누르면 `showDatePicker`(2000~2100, 처음 값 = 현재 값 → 끝 날짜는 시작 날짜 → 오늘), **길게 누르면 지움**, 툴팁 `pickTooltip`. 날짜 글 `2026.11.29`, 없으면 `-`. 남은일수 = 끝 − 오늘(날짜만): `D-12` / `D-Day` / `D+3` / 끝 없으면 `-`.
  - 값: `lib/services/list_period.dart` `ListPeriod{start, end}`(가변 객체). main이 리스트마다 하나씩 갖고(`_sidebarPeriod`, `_awarenessPeriod`) 사이드바 `period:`로 넘겨 **닫았다 열어도 유지**(runRecords와 같은 방식, null이면 사이드바가 따로 만듦 — 테스트용). 새로만들기 `clear()`, 불러오기 `setFrom(data.period ?? 빈 값)`, 저장 `serialize(period:)`. `applyFoldState`도 디스크의 기간 줄을 그대로 다시 쓴다. 파일 줄 `[PERIOD] 시작 ~ 끝`(한쪽 없으면 빈칸, 둘 다 없으면 줄 없음), 줄 없는 예전 파일은 빈 기간. 방법 검토: A. main 보관 가변 객체 + 파일 줄 / B. 다시 열 때 파일에서 읽기(저장 전 값 사라짐) → A.
  - 주의: 1.7.x 이하 앱으로 새 파일을 열면 `[PERIOD]` 줄이 항목 글로 보인다(예전 앱은 이 줄을 모름).
- **닫기 줄·실행 박스 자리** (2026-11-30 사용자 지시, 그림: 제목 글자에 X, 실행 박스를 아래로; 사용자 선택 "파란 줄 안 왼쪽", 두 리스트 동일): 맨 윗줄에는 닫기(X)만 `Align`(끝장 오른쪽 / 알아차림 왼쪽)으로 둔다. 제목 글자(`ListSidebarSpec.title`)는 **없앴다. 다시 만들지 않는다.** 실행 박스는 기간 박스 윗칸에 둔다(순서는 바로 아래 '윗칸 순서·목표수량', v1.8.1에서만 문구 왼쪽이었음). `responsiveFontSize` = `(짧은 변 * 0.03).clamp(11, 18)`은 제목 입력칸 글자에 계속 쓴다. 
- **윗칸 순서·목표수량** (2026-11-30 사용자 지시 "실행:90% 계획:10% 글자를 실행 누적 앞으로, 실행누적 뒤에 목표수량을 실행누적 카운터와 동일한 구조로", 사용자 선택 "날짜도 함께 표시", 두 리스트 동일): (v1.10.1부터 목표 박스는 제목 줄로 내려감, 위 '배치') `ListPeriodBox(headerTrailing: [RunCounterPanel])`. 윗칸(가로 패딩 8) = `FittedBox(scaleDown, Row[문구, 12(headerGap), 실행 누적])` 가운데, 둘이 **한 묶음으로** 줄어든다(문구에 FittedBox를 따로 두지 않음).
  - 공용 모양 `lib/widgets/counter_box.dart` `CounterBox(label, valueLabel, value, savedDate, enabled, upTooltip, downTooltip, onChange(±1))`(사본 reference). `RunCounterPanel`은 값 계산만 하고 이것을 그린다.
  - **목표 [텍스트 입력]** (2026-11-30 사용자 지시 "목표 [테스트 입력] 날짜 누적 수량 카운터 형태로 변경" — '테스트'는 텍스트의 오타로 확인, 사용자 선택 "자유 글", 두 리스트 동일, v1.10.0): 박스 = `목표 [입력칸] MM.dd 누적 N ↑↓`. `CounterBox(labelTrailing:)`에 `lib/widgets/target_name_field.dart` `TargetNameField`(폭 110, 글자 13, letterSpacing 0 — 기본 0.5면 힌트가 잘림(그림에서 발견), 한 줄, 검정 0.3 채움, 모서리 4, 힌트 `텍스트 입력`)를 넣는다. 입력칸은 파일이 없어도 쓸 수 있다(화살표만 멈춤). 글 = `ListPeriod.targetName`(사이드바 `_targetNameController`의 onChanged로 대입, 불러오기·새로만들기 때 다시 채움), 파일 줄 `[TARGET_NAME] 글`(`[PERIOD]` 다음, 빈 글이면 줄 없음, 앞뒤 공백 자름), 저장 버튼으로 남음. **글만 바뀌면 날짜는 그대로.** 1.9.x 이하 앱은 이 줄을 항목 글로 본다. 방법 검토: A. CounterBox에 labelTrailing / B. 목표 전용 박스 → A.
  - 목표수량(화면 이름은 위 `목표`): valueLabel `누적 `(v1.9.x에서는 label `목표수량`, valueLabel 없음), 날짜 = `_period.targetDate`(실행 날짜와 따로), 멈춤 조건도 같은 `_runCounterEnabled`, 툴팁 `목표 누적 늘리기/줄이기`. 값 = `ListPeriod.target`(0~`maxTarget` 9999, `changeTarget`) — main이 리스트마다 가진 period에 있어 따로 유지되고, 새로만들기 0, 불러오기 파일 값, **저장 버튼으로** 파일에 남는다. 파일 줄 `[TARGET] 30`(`[PERIOD]` 줄 다음, 날짜가 없어도 씀, 0이면 줄 없음), 접기 저장에도 유지. 줄 없는 예전 파일 = 0. 1.8.x 이하 앱은 이 줄을 항목 글로 본다.
  - 방법 검토: A. CounterBox를 떼어 함께 씀 + ListPeriod.target / B. 실행 박스 복사 + main 상태 추가 → A. 테스트 주의: 카운터가 둘이라 화살표·날짜 찾기는 `RunCounterPanel` 안(descendant)이나 first/last로 한다.
  - 작업 요령(2026-11-30 재발): 긴 bash 명령 하나에 큰 heredoc 여러 개를 넣으면 `unexpected EOF`로 실패한다 → 처음부터 Write로 .py를 만든다.
- 버튼 순서와 색: 새로만들기(`Icons.note_add`, purpleAccent) · 저장(`Icons.save`, blueAccent) · 불러오기(`Icons.file_open`, greenAccent) · 폴더관리(`Icons.folder`, orangeAccent). `ElevatedButton.icon`, 배경 `color.withValues(alpha: 0.3)`, 아이콘 14, 글자 12 흰색, 모서리 8.
- **서식 툴박스** (2026-11-25 사용자 지시 "컬러·글자크기·중앙줄·언더바·기울기 툴박스를 첨부 이미지 2개 참조, 위치는 우측", 두 리스트 동일): (v1.10.1부터 툴박스는 제목 줄 오른쪽, 위 '배치'. 다음은 v1.10.0까지의 자리) 동작 버튼 줄을 `Row[ Expanded(버튼 Wrap), SizedBox(8), SizedBox(width: (160*_uiScale).clamp(0, (currentWidth-20)*0.3), FittedBox(scaleDown, centerRight, TextFormatToolbox)) ]`로 만든다. 폭을 30% 이하로 묶는 이유: flex 3:2로 나누면 기본 폭에서 버튼 4개가 두 줄로 밀린다.
  - **목록은 숨겨 두고 아이콘 버튼으로 연다** (2026-11-25 사용자 지시 "컬러 리스트, 글자 편집 리스트 아이콘 버튼을 만들어서 숨겨라", 두 리스트 동일): `TextFormatToolbox`는 StatefulWidget, 상태 `_showColors`·`_showFormat`(처음 둘 다 false, 따로 토글). 평소엔 오른쪽 정렬 `Row[ 🎨 palette_outlined(툴팁 `글자 색 목록 열기/닫기`, 고른 항목에 색이 있으면 아이콘이 그 색), 6, text_format(`글자 편집 목록 열기/닫기`) ]`만 보인다. 버튼 30×26, 모서리 6, 닫힘 2B2B2B·white12 테두리 / 열림 white 0.18·white38 테두리. 연 목록은 그 아래(간격 4) 색 칸 줄 → 편집 판 순서로 나온다. 여닫기는 항목을 고르지 않아도 되고, 흐림(0.45)·`서식을 바꿀 항목을 먼저 누르세요` 툴팁은 펼친 목록에만 붙는다.
  - `lib/widgets/text_format_toolbox.dart` `TextFormatToolbox(style, onChanged, scale)`: `style` = 선택 구간 첫 글자의 서식(null이면 선택 없음), `onChanged`는 **글자마다 적용할 함수** `ItemTextStyle Function(ItemTextStyle)`를 넘긴다(켜기/끄기 값은 첫 글자 기준으로 정함). 색 목록 줄 = 색 칸 22×22(팔레트 6색 + 진회색 444444=기본 흰색, 고른 칸에 검은 ✓, 툴팁 `글자 색`/`기본 색(흰색)`), 편집 판(2B2B2B, 모서리 8, white12 테두리) = `B`(굵게) · `format_italic`(기울임) · `format_underlined`(밑줄) · `format_strikethrough`(가운데 줄) · `text_decrease`(`글자 작게`) · `text_increase`(`글자 크게`). 켜진 버튼은 white 0.18 배경. 첨부 이미지의 목록(≡) 아이콘은 넣지 않았다.
  - 글자 크기는 **팝업 메뉴를 쓰지 않는다**(2026-11-25): 팝업은 입력칸 포커스를 빼앗아 드래그한 글자 선택이 풀린다(테스트에서 확인). 그래서 바로 누르는 A−/A+ 두 버튼으로 크기 단계를 옮긴다.
  - 대상 항목: 상태 `_styleTarget`(항목 **객체**). 항목 TextField를 `Focus(onFocusChange: 포커스 받으면 대상으로)`로 감싸고 `onTap`·접힌 글 누르기에서도 정한다(드래그 선택은 onTap이 안 불려서 Focus가 필요). 대상 항목 박스 테두리는 `_spec.selectAccent` alpha `selectBorderAlpha`(0.6) — 끝장 orangeAccent / 알아차림 blueAccent(v1.17.0부터 교환, 예전 v1.16.x 이하는 자기 accent), 나머지 white10.
  - **방향키 = 그 항목 글 안 커서만** (v1.18.6 사용자 지시 "작성된 리스트 박스 안 글자 위치를 키보드 상하좌우로 자유롭게 이동, 키보드로 다른 리스트 이동은 하지 말아라" + 답 "글에서 좌우상하 이동키를 사용할 수 있게"): `_onListKey`는 ↑↓←→만 본다. 주 포커스가 항목 글 입력칸(`ListSidebarItem.focusNode`)이면 ignored → TextField가 커서를 옮김(맨 위 줄 ↑는 글 처음, 맨 아래 줄 ↓는 글 끝 — 다른 항목으로 가지 않음), 아니면 handled(리스트 밖 방향 포커스 이동 막기). **아래 v1.17.0 '↑↓ = 선택 이동'과 `_selectItem`·`selectScrollDuration`은 이 지시로 없앴다 — 다시 넣지 않는다.** 테스트 '두 리스트: 선택 테두리는 상대 리스트 색, 방향키는 그 항목 글 안에서만 커서 이동'(2줄 항목에서 ↑ 첫 줄·↓ 둘째 줄·←→ 한 칸씩·끝에서 멈춤, 선택·포커스 그대로, 목록 포커스에서 방향키 무시).
  - **Home/End = 항목 글 전체의 맨 앞/맨 끝** (v1.19.0 사용자 지시, 선택 "항목 글 전체의 처음/끝", 두 리스트): `_onListKey`가 글 입력칸일 때 `ExtendSelectionToDocumentBoundaryIntent`를 부른다(Shift면 거기까지 선택). 순번 입력칸은 기본 동작.
  - **마지막 선택 위치** (v1.19.0 사용자 지시 "최종 선택했던 위치를 기록, 같은 파일을 열면 그 위치를 선택 상태로, 순서를 바꾸는 게 아니라 스크롤 이동", 두 리스트): `_select(item)`(선택은 반드시 이것으로)·저장 때 `ListPositionService`(`문서/FlowSettings/list_positions.json`, {경로: {i 번호, t 글}}, 최근 200개)에 남기고, 불러오기·사이드바 다시 열기에서 `_restorePosition`이 선택 + 스크롤(위에서 30%). 리스트 txt는 안 바꾼다. 번호가 어긋나면 글이 같은 가까운 항목. 항목 높이가 제각각이라 비율로 뛴 뒤 한 화면씩 다가간다(항목 id = GlobalKey). 테스트 `test/list_position_test.dart`.
  - (없앤 규칙) **키보드 ↑↓ = 선택 이동** (v1.17.0 사용자 지시 "키보드 상하 화살표로 선택된 항목도 위/아래로", 선택 "선택만 이동(순서는 그대로), 마우스는 선택만", 두 리스트 동일): 항목 `ListView`를 `Focus(focusNode: _listFocus, onKeyEvent: _onListKey)`로 감싼다. 목록 안(항목 입력칸 포함)에 포커스가 있으면 ↑↓는 글 커서 이동 대신 `_styleTarget`을 이웃 항목으로 옮기고 `handled`(맨 위·아래에서는 그대로, 순번 입력 중이면 무시). `_selectItem(item, down:)`: 그 항목 입력칸(`ListSidebarItem.focusNode`, TextField `focusNode:`)에 포커스, 접힌 항목이면 `_listFocus`에 포커스, `Scrollable.ensureVisible`(150ms, 아래로 갈 때 keepVisibleAtEnd / 위로 keepVisibleAtStart). 항목 focusNode는 controller와 같은 곳(`_clearAll`, `_handleDelete`)에서 dispose. 부모 Focus의 onKeyEvent가 앱 위쪽 `DefaultTextEditingShortcuts`보다 먼저 키를 받는다. **←→도 박스 안에서만** (v1.18.4 사용자 지시 "키보드 상하좌우 이동 시 리스트 박스 안에서만"): 주 포커스가 항목 글 입력칸(`ListSidebarItem.focusNode`)이면 ignored(글 커서 이동), 아니면(접힌 항목처럼 `_listFocus` 등) handled — 그대로 두면 앱의 방향 포커스 이동(DirectionalFocusIntent)으로 리스트 밖 버튼으로 나갔다. 같은 테스트가 ←→ 뒤 포커스 유지·목록 포커스에서 ←→ 무시를 검사(고치기 전 실패 확인). 테스트 `goal_list_sidebar_test` '두 리스트: 선택 테두리는 상대 리스트 색, ↑↓로 선택이 이웃 항목으로 옮겨간다'(onKeyEvent를 빼면 실패 확인). 툴박스는 `TextFieldTapRegion`(눌러도 입력칸 포커스·선택 유지) → `ListenableBuilder(listenable: 대상 controller ?? _noTarget)`(선택이 바뀌면 다시 그림)으로 감싼다. 글자를 선택하지 않으면 펼친 목록이 흐림(0.45)·눌리지 않음·툴팁 `서식을 바꿀 글자를 먼저 드래그해 선택하세요`. 새로만들기·불러오기는 `_styleTarget = null`, 대상 항목을 지우면 null.
  - 항목 클래스의 controller는 `StyledTextController`(`lib/widgets/styled_text_controller.dart`): 글자별 서식 `charStyles`(항상 글 길이와 같음), `spans` get/set, `lastRange`(지금 선택 또는 마지막으로 드래그한 구간 — 선택이 -1로 바뀌는 포커스 해제 때는 기억 유지, 커서만 옮기거나 글이 바뀌면 잊음), `styleAtRange()`, `applyToRange(edit)`, `styledSpan(base, displayText:)`, `buildTextSpan`(서식·한글 조합 밑줄 경계에서 나눔). `set value`에서 앞뒤 같은 부분을 비교해 바뀐 자리만 서식 목록을 늘리고 줄인다(새 글자는 바로 앞 글자 서식을 이어받음). `_buildItemText`의 textStyle은 기본(white, `_sz(14)`)이고, 한 줄 넘는지 계산과 접힌 글(`Text.rich`)은 `styledSpan`을 쓴다. 저장 `spans: 리스트.map((x) => x.controller.spans)`, 불러오기 `..controller.spans = data.spans[i]`. 서식은 **저장 버튼으로 파일에 남는다**.
- 패널을 누르면(`Listener.onPointerDown`) `onBringToFront`로 위에 올린다.

### 항목 박스 (`_buildBubbleItem`, 두 위젯 동일 — 2026-11-20 사용자 지시)

- 행: `_buildNumberBadge(index)` → `SizedBox(10)` → `Expanded(_buildItemText(항목, index))`. 박스 padding `fromLTRB(15, 5, 15, 5)`, 테두리 항상 `Colors.white10`.
- **항목 도구 줄** (2026-11-24 사용자 지시 "리스트 옆에 +,-,... 그룹 제거하고, 접기펴기 버튼 좌우에 배치", 두 리스트 동일): 예전 오른쪽 `more_vert`→펼침 묶음(↑↓🎯+−>)과 `_activeActionIndex`는 **없앴다. 다시 만들지 않는다.**
  `_buildItemText`의 Column 맨 위에 `_buildItemToolbar(항목, index, isLong)`을 **모든 항목에 항상** 둔다: `Row[ Expanded(FittedBox(scaleDown, centerRight, 왼쪽 묶음)), SizedBox(width 50, Center(_buildFoldBox(항목, isLong))), Expanded(FittedBox(scaleDown, centerLeft, 오른쪽 묶음)) ]`. 가운데 폭을 고정해 버튼 위치가 항목마다 같고, 좁은 폭에서는 양쪽 묶음만 줄어든다(넘침 없음).
  - 왼쪽: ↑ `arrow_upward`(orangeAccent, 툴팁 `위로 이동`, `_moveUp`) · ↓ `arrow_downward`(orangeAccent, `아래로 이동`, `_moveDown`) · 🎯(두 리스트) `gps_fixed`(greenAccent, `메인 화면으로 보내기`, `_sendToMain`). **켜짐/꺼짐 색** (2026-11-26 사용자 지적 "버튼이 눌러 있는지 알 수 없다, 설정 안 된 것은 더 어둡게"; 원인: 🎯가 항상 같은 greenAccent였고 사이드바는 메인에 무엇이 보내졌는지 몰랐음): main의 `_selectedSubGoal`을 `GoalListSidebar(selectedGoal:)` → `ListSidebar.selectedItem`으로 넘기고, `ListSidebar.sendSummary(항목 글)`(첫 줄, 12자 넘으면 `12자...` — `_sendToMain`이 보내는 값과 같은 함수)이 같으면 켜짐: 아이콘 `sendOnColor`(greenAccent) + `DecoratedBox` 배경 `sendOnBackground`(greenAccent 0.25, 모서리 8). 아니면 `sendOffColor`(greenAccent 0.3), 배경 투명. 같은 🎯를 다시 누르면 main이 ''로 바꿔 꺼진다.  방법 검토: A. main 선택값을 넘김 / B. 사이드바 안에 따로 상태 → A(메인에서 닫아도 바로 맞음, 상태 하나). 테스트: `goal_list_sidebar_test` '보낸 항목의 🎯만 밝고 나머지는 어둡다'.
  - **끝장 🎯 → 집중모드** (2026-12-06, v1.11.0): 설정의 집중모드가 켜져 있으면 main `onSelectGoal`이 `_selectForMain` 뒤 보낸 경우에만 전체화면 집중모드 안내를 시작한다(끝장만, 알아차림 🎯는 아님). 공용 `list_sidebar.dart`는 바꾸지 않았다. 자세한 규칙: `flow-focus-mode`.
  - **알아차림 🎯** (2026-11-26 사용자 지시, 첨부 그림의 끝장 🎯·날짜를 알아차림에도): `AwarenessListSidebar`에 `onSelectItem`·`onDeleteItem`(필수)·`selectedItem` 추가 → `ListSidebar`에 그대로 넘긴다(공용 코드라 🎯·켜짐/꺼짐 색 동일, 날짜는 원래 공용 `RunCounterPanel`이라 이미 있음). main은 목표 칸 하나(`_selectedSubGoal`)를 함께 쓰고 `_mainFromAwareness`로 어느 리스트에서 보냈는지 기억한다: `TopBar.sidebarGoals` = 보낸 리스트의 항목(`List<ListSidebarItem>`로 타입을 넓힘), 🎯 켜짐(`selectedGoal`/`selectedItem`)은 보낸 리스트에만 넘긴다. `_selectForMain(g, fromAwareness:)`: 같은 리스트의 같은 항목이면 끄고, 다르면 바꿈. 빈 값(새로만들기·불러오기)은 **그 리스트에서 보낸 것일 때만** 지운다(다른 리스트를 불러와도 목표 칸이 안 지워짐). `_deleteFromMain`도 같은 리스트일 때만. 방법 검토: A. 목표 칸 하나 공유 + 출처 기억 / B. 알아차림 전용 칸 새로 → A. 테스트 `알아차림 리스트: 🎯로 보내고, 보낸 항목만 밝다`.
  - 오른쪽: + `add_circle_outline`(blueAccent, `아래에 항목 추가`, `_addItem`) · − `remove_circle_outline`(white38, `항목 삭제`, `_handleDelete`).
  - `_iconBtn(icon, color, onPressed, tooltip)`: `IconButton` 아이콘 18, `constraints: BoxConstraints()`, padding 가로 6 세로 2.
- **순번 직접 변경**: 순번 `CircleAvatar`(radius 12, white24)를 `Tooltip('눌러서 순번 변경')`+`InkWell(CircleBorder)`로 감싼다. 누르면 그 자리가 폭 40 숫자 입력칸(`_numberController`/`_numberFocus`, `autofocus`, `digitsOnly`, 가운데 정렬, 글자 12, 채움 white24, 모서리 12, 테두리 끝장 blueAccent / 알아차림 orangeAccent)으로 바뀐다(`_numberEditIndex`).
  `_applyNumberEdit()`가 엔터(`onSubmitted`), 포커스 잃음(`_numberFocus` 리스너), **저장 버튼(`_saveToFile` 맨 앞)**에서 불린다: 입력값-1을 `0..길이-1`로 clamp해 `removeAt`/`insert`로 옮기고(나머지 순번은 자동으로 밀림), 숫자가 아니면 그대로 둔다. `onGoalsChanged`/`onItemsChanged` 호출. `_clearAll`은 `_numberEditIndex = null`.
  `dispose()`에서 리스너를 먼저 떼고 focus/controller를 해제한다(해제 중 setState 방지).
- **긴 항목 접기/펼치기**: 항목 클래스에 `bool collapsed = false`. **파일에 저장한다** (2026-11-21 사용자 지시 "접거나 펼친 상태 그대로 유지", 원인: 예전엔 화면 전용이라 다시 불러오면 모두 펼쳐졌음).
  - 파일 형식: 접힌 항목은 블록 머리 바로 다음 줄에 `[FOLDED]`(`ListFileService.foldedMarker`)를 둔다. 예: `[GOAL:1]` / `[FOLDED]` / 내용 / `[END_GOAL]`. 표시가 없으면 펼침(예전 파일 호환). `ListFileData.collapsed`(items와 같은 길이), `serialize(collapsed:)`.
  - 저장 버튼: `collapsed: 리스트.map((x) => x.collapsed).toList()`. 불러오기: `..collapsed = data.collapsed[i]`.
  - 접기/펼치기 버튼과 접힌 글 누르기는 `_setCollapsed(항목, 값)`을 부른다: setState 후 열린 파일(`_currentFilePath`)이 있으면 `ListFileService.applyFoldState(디스크 내용, kind:, screenItems: [(text:, collapsed:)])`로 **접힘 표시만** 바꿔 바로 쓴다(제목·항목·카운터는 디스크 그대로. 짝짓기: ① 같은 글끼리 화면 순서대로 ② 남은 항목(저장 전에 글을 고친 항목)은 같은 순번끼리 ③ 짝 없는 디스크 항목은 그대로). 파일 쓰기는 `_foldWrite = _foldWrite.then(...)`으로 순서대로 한다(빨리 여러 번 눌러도 마지막 상태가 남게). 그래서 저장 안 하고 앱을 꺼도 유지되고, 저장 안 한 편집은 파일에 섞이지 않는다.
  - 사용자 지적(2026-11-21 "저장 버튼을 누를 때만 유지된다"): 원인은 ① 글자만으로 짝지어 저장 전에 고친 항목의 접힘이 빠짐 ② 비동기 쓰기가 겹쳐 앞선 상태가 덮어씀. 위 ②·순차 쓰기로 고쳤다.
  - **검사 방법(사용자 지시)**: 실제 파일로 "A 열기 → 접기/펼치기(저장 안 함, 글 수정 포함) → B 열기 → A 다시 열기 → 상태 그대로"를 `test/fold_persist_test.dart`가 두 리스트 모두 검사한다. 가짜 파일 선택창은 `class _FakePicker extends FilePicker`(같은 토큰이라 `FilePicker.platform =` 가능), 실제 파일 IO는 `runAsync(delay)`+`pump`를 여러 번 반복해 기다린다(한 번으로는 불러오기가 안 끝남). 접은 뒤엔 `펼치기` 툴팁 순번이 바뀌므로 `at(i)`를 항목 순서로 다시 계산한다.
  - 앱 실행 중에는 main이 항목 객체를 보관하므로 사이드바를 닫았다 열어도 유지.
  **접기 박스 `_buildFoldBox`** (2026-11-24 사용자 지시 "접기 버튼은 가능하든 안 하든 사각형 박스로 아웃라인과 컬러 표시, 접기가 가능하면 그때 방향 모양"): 도구 줄 가운데 칸에 **모든 항목에 항상** 24×20 사각형(모서리 4)을 둔다. 색은 끝장 blueAccent / 알아차림 orangeAccent. 접을 수 있으면 채움 alpha 0.25·테두리 alpha 0.9(두께 1.2) + 안에 방향 아이콘(흰색 18) + `Tooltip`·`InkWell`로 눌림, 접을 수 없으면 채움 0.08·테두리 0.35, 아이콘·툴팁·눌림 없음.
  접을 수 있는지는 `_buildItemText`의 `LayoutBuilder`+`TextPainter(maxLines: 1, 글자 14 흰색)`로 **한 줄을 넘는지** 판단한다(`isLong`). 펼쳐진 상태 `Icons.keyboard_arrow_up`(^, 툴팁 `접기`), 접힌 상태 `Icons.keyboard_arrow_down`(v, 툴팁 `펼치기`).
  접힌 상태는 줄바꿈을 공백으로 바꾼 첫 줄 `Text(maxLines 1, ellipsis)`만 보이고, 글을 누르면 펼쳐진다. 입력 중(`onChanged`)에는 `setState`로 다시 그려 한 줄을 넘는 순간 버튼이 나타난다.

## 6. 코드 스타일

- 주석과 사용자에게 보이는 문구는 한국어. 주석은 "왜"를 적는다.
- `Platform.pathSeparator`로 경로를 만든다(저장 경로 조합의 기존 `'$path/$fileName'`은 유지).
- 두 사이드바의 동작·화면은 `list_sidebar.dart` 한 곳에서 고친다(자동으로 두 리스트 모두 바뀜). 리스트마다 달라야 하는 값은 `ListSidebarSpec`에 필드를 더하고 `.goal`·`.awareness` 두 상수에 값을 넣는다. 두 래퍼 파일에 기능 코드를 다시 넣지 않는다.
- 사용자가 한 리스트만 말해도 두 리스트에 함께 적용하고, **답변 첫 부분에 "끝장 리스트·알아차림 리스트 둘 다 적용"과 리스트별 확인 방법을 분명히 쓴다** (2026-11-21: 두 리스트에 다 적용했는데 답변이 끝장 리스트 위주라 사용자가 "알아차림 리스트도 동일하게 적용"을 다시 요청함).
- 리스트 종류에 따라 달라지는 값은 `ListFileKind`에 두고 하드코딩하지 않는다.
- `withOpacity` 대신 `withValues(alpha:)`.
- txt 파일은 UTF-8, 줄바꿈 `\n`.

## 7. 테스트 (반드시 통과)

- **리팩터링(동작은 그대로, 코드만 정리)일 때 픽셀 동일 검사** (2026-11-25): `integration_test/identity_snapshot_test.dart`가 실제 윈도우 앱으로 두 사이드바(기본·툴박스 펼침·순번 편집)와 상단바(보내기 전·후) 8장을 PNG로 찍는다(커서 깜빡임은 `EditableText.debugDeterministicCursor = true`로 고정 — 안 하면 커서 2px 선 때문에 가끔 다름). ① 바꾸기 전 코드로 `flutter test integration_test/identity_snapshot_test.dart -d windows --dart-define=OUT=build/identity_before` (이미 바꿨으면 `git stash push -q -- lib`로 잠시 되돌려 찍고 `git stash pop`) ② 바꾼 뒤 `OUT=build/identity_after` ③ `python tools/compare_snapshots.py build/identity_before build/identity_after` → `모두 같음`이어야 한다(다르면 `diff_<이름>.png`).

- `test/list_file_service_test.dart`: 종류별 왕복, 접힘 `[FOLDED]` 왕복·`applyFoldState`(디스크 제목/항목/카운터 유지)·예전 파일은 펼침, 폴더·카운터 줄 분리, 다른 리스트 카운터 무시, 예전 번호 형식 읽기, `pickerInitialDirectory` 정규화, `saveTargetPath`(같은 제목 덮어쓰기·다른 제목 새 파일·번호 붙이기·번호 붙은 파일 인정·특수문자·실제 파일 유지).
- 기간 박스 (2026-11-29): `list_file_service_test` `<kind> 기간 줄 저장·읽기·접기 저장 뒤에도 유지`·`남은 일수 글`, `goal_list_sidebar_test` `두 리스트: 기간 박스는 닫기 줄 아래, 제목 입력칸 위`(360/768 폭 예외 없음)·`기간 박스: 남은 일수는 끝나는 날짜 - 오늘, 길게 누르면 지운다`.
- `test/run_counter_service_test.dart`: 줄 생성/읽기, 일반 줄 무시, 접두어가 다른 줄 무시, `todayKey`.
- `test/list_file_service_test.dart` (2026-11-25): 두 리스트 `[SPAN]` 구간 왕복, 서식 없는 항목은 줄 없음, `applyFoldState` 후 구간 유지, 예전 `[STYLE]` 줄은 항목 전체 구간으로 읽힘.
- `test/fold_persist_test.dart`(2026-11-25 메모: 실제 파일 IO를 기다리는 테스트라 전체 테스트 중 PC가 바쁘면 가끔 `[true, false, true]` 대신 `[false]`로 실패한다. 이 파일만 다시 돌려 3번 통과하면 시간 문제다. 코드 탓으로 고치기 전에 먼저 따로 돌려 본다): 저장 없이 접기/펼치기 → 다른 파일 → 다시 열기 상태 유지(두 리스트, 실제 파일).
- `test/goal_list_sidebar_test.dart`: 알아차림 사이드바는 전달받은 카운터만 바꾼다, `실행` 글자만 보이고 오늘 숫자 없음·화살표가 `누적 N`(findRichText)을 바꿈, 제목 글자 없음·기간 박스 윗칸은 문구 → 실행 박스(시작날짜 위, 닫기 아래)·X와 같은 줄에 동작 버튼·기간 박스 아래 제목 → 목표 → 서식 한 줄(세로 가운데 같음)·화살표 세로(누적 오른쪽)·높이 56 미만·360/768 폭 예외 없음, 폭 600 화면(사이드바 288)에서 항목 글자 14 미만·9.8 이상(두 리스트), 360/768/1280 폭에서 예외 없음, 순번 입력+엔터로 이동·범위 밖 번호는 맨 뒤, 긴 항목에만 접기/펼치기 버튼(두 리스트), 도구 줄(more_vert 없음·↑ 접기 왼쪽·+ 오른쪽·버튼 동작, 🎯는 끝장만), 접기 박스(24×20)는 모든 항목에 있고 방향 아이콘(크기 18 — 실행 카운터 화살표와 구분)은 긴 항목에만, 
- 테스트 추가 요령(2026-11-24): Dart 문자열의 `
`이 든 코드를 bash heredoc 안 python으로 끼워 넣으면 실제 줄바꿈이 되어 파싱 오류가 난다. 그런 코드는 Edit 도구로 넣는다. 접기 아이콘은 실행 카운터 화살표(크기 20)와 같은 아이콘이므로 찾을 때 `size == 18`로 구분한다.
- 서식 툴박스(2026-11-25): 두 리스트에서 처음엔 `기울임`·`글자 색`이 없고 `글자 편집 목록 열기` 버튼이 `폴더관리` 오른쪽, 열면 보이고 `… 닫기`로 숨음. 선택 없이 누르면 안 바뀜. `항목글자`의 1~3(목글)만 선택하고 굵게·기울임·밑줄·가운데 줄·색·`글자 크게`를 누르면 그 두 글자만 바뀌고(앞뒤 글자는 기본), `styledSpan`이 `항|목글|자`로 나뉘며, 버튼을 눌러도 `lastRange`가 (1,3) 그대로, 앞에 글자를 넣으면 구간이 (2,4)로 밀린다.
- 스크립트 요령(2026-11-25): 여러 줄 Dart 코드를 끼워 넣는 python은 bash heredoc 대신 **Write 도구로 .py 파일을 만들어** 실행한다(heredoc·f-string 안의 `\n`이 실제 줄바꿈이 되어 두 번 실패). `s.index("child: TextField(")`는 순번 입력칸이 먼저 걸리므로 기준 문자열 다음부터 찾는다.

## 열고 닫을 때 슬라이드 (v1.18.4 사용자 지시 "끝장 리스트·알아차림 리스트 슬라이드 서서히 밀려나오고, 서서히 들어오는 효과", 두 리스트 동일)
- `lib/widgets/slide_panel.dart` `SlidePanel(show, fromRight, child)`: AnimationController 열기 **1200ms** easeOutCubic / 닫기 **1000ms** easeInCubic(v1.18.6 사용자 지시 "1초 이상 서서히"; v1.18.4는 300/260ms), `FractionalTranslation(±(1−t), 0)` + `Opacity(t)`. 닫혀서 움직임이 끝나면 `SizedBox.shrink`(자식 빠짐 = 예전 `if (_showSidebar)`처럼 닫으면 화면에서 없어지고, 상태는 main이 보관하는 값으로 다시 연다).
- main: `_buildGoalSidebar()`·`_buildAwarenessSidebar()`를 **늘** Stack에 넣고(위아래 순서 `_awarenessSidebarOnTop` 그대로), 각 `Positioned` 안에서 `SlidePanel(show: _showSidebar / _showAwarenessSidebar, fromRight: 끝장 true / 알아차림 false)`로 감싼다. 숨은 패널은 폭 0이라 누름을 막지 않는다.
- 테스트 `test/slide_panel_test.dart`(반쯤 열린 때 0<이동<1, 닫는 중에도 보임, 끝나면 없음). 방법 검토: A. 재사용 SlidePanel / B. 두 사이드바 안에 각각 애니메이션 → A(대칭·코드 하나).

