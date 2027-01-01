# Flow (FlowWork)

윈도우용 Flutter 집중·스케줄 앱. 성공의 열쇠(끝장 리스트)와 알아차림 리스트, 타이머, 실행 카운터가 있다.

## 제 1원칙 (2026-11-12 사용자 지시, 모든 규칙보다 먼저)

**skill을 시작 전, 끝난 뒤 항상 검사하고 기록한다. 말하지 않아도 한다.** (2026-11-21 재지시 "내가 명령하지 않아도, skill에 저장해라") 사용자가 문제·불편을 말하면 고친 뒤 원인과 규칙을 맞는 skill에 저장한다. 맞는 skill이 없으면 새로 만들고 아래 표에 추가한다. 답변에는 어느 skill에 무엇을 저장했는지 한 줄로 보고한다. 시작 전에는 아래 표에서 맞는 SKILL.md를 다시 열고 관련 줄을 grep으로 확인한다. 끝난 뒤에는 `flutter analyze lib test`, `flutter test`로 검토하고 새로 정한 규칙·절차를 SKILL.md에 기록한다.

## 이해한 내용 먼저 확인 (2026-11-28 사용자 지시, 항상)

코드·skill을 바꾸는 요청은 작업 전에 내가 이해한 내용(무엇을, 어디서 어디로, 어떻게 바뀌는지)을 AskUserQuestion으로 보여 주고 사용자가 맞다고 하면 실행한다. 질문 답·앱 실행처럼 아무것도 바꾸지 않는 요청은 바로 한다. 확인 뒤의 검토·skill 기록·버전·커밋·push·앱 실행은 묻지 않는다. 자세한 절차: `flow-skill-record`.

## 일은 팀이 한다 (2026-12-28 사용자 지적, 항상)

"왜 Flow T0 밑의 팀은 아무것도 안 하고 있지? … 자문단은 사용자에게 자문만, 실제 일은 T0와 밑의 팀원이 한다." 원인: 대화 본체가 v1.20.0·v1.20.1 코드를 직접 고쳐 T1~T3가 12-18부터 '대기'. → 앱 코드 수정은 Agent 도구로 팀 에이전트에 맡긴다(`.claude/agents/`, 2027-01-01 재구성 — 화면 이름 = 팀원, `03.Agents\관리\사용자\Flow\구조도.md` ③): 리스트(끝장·알아차림·Daily·실행 카운터) = `t1-리스트-스케줄`, 집중(메인 화면·타이머·집중모드·메모) = `t2-타이머-알아차림`, 창·모드(모드·Trip·상단바·설정 창) = `t3-창-영상`, **화면에 없는 기능(저장·설정 저장·창/모니터·영상/소리, `lib/engine/`) = `t4-저장-엔진`**(2027-01-01 새 팀, 대화를 새로 열어야 에이전트 목록에 보임 — 안 보이면 general-purpose에 팀 파일을 읽게 해서 맡김), 시험·디자인 점검 = `t6-quality` (에이전트 이름 subagent_type은 파일 이름 그대로라 바꾸지 않음). 설정 창 '칸'은 그 기능 팀(타이머 시간 칸 = T2, 여행배경 칸 = T3), `lib/main.dart`는 네 팀이 같이 써서 한 번에 한 팀씩. T0(대화 본체)는 나누기·끝 기준·확인·전달·skill 기록·버전·커밋만. T8은 자문만. 장치: `.claude/hooks/list-sidebar-reminder.sh`가 요청마다 이 줄을 넣는다.

## 코드 3구역 (2027-01-01 사용자 지시 "3종류로 분리해라", 항상)

`lib/client/` 클라이언트(화면, T1~T3) → `lib/engine/` 코어엔진(저장·창·영상, T4) → `lib/common/` 공통(함께 쓰는 값) 한 방향으로만 import한다. 화면 파일에 파일 저장·창 조작 코드를 새로 쓰지 않고 `lib/engine/`에 둔다. 시험 `test/layer_test.dart`가 지킨다. `lib/main.dart`·`lib/app_version.dart`는 그 자리.

## 수정 전 (2026-11-25 사용자 지시, 항상)

고치기 전에 빠르고 쉬운 방법을 **2개 이상 비교**하고 가장 쉽고 빠른 방법을 **직접 골라 바로** 진행한다(묻지 않음). 단, **skill 규칙·기본 원칙(모듈화, 코드 크기 최적화, 실행 속도 최적화, 오토레이아웃, 이름 붙은 상수, 예전 파일 호환, 두 리스트 대칭, 검토 절차)을 어기는 방법은 후보에서 뺀다**. 답변에 `방법 검토: A. … / B. … → A 선택 (이유, 규칙 OK)`만 표시한다. 자세한 규칙·원칙 목록: `flow-skill-record`.

## 작업이 끝나면 (묻지 말고 이 순서로)

1. `flutter analyze lib test` / `flutter test` 통과 (기존 경고 7개만 남아야 함 — main.dart curly_braces 7개, v1.21.1부터. 2026-11-24 goal_title_display viewportHeight 경고 해소)
2. 화면(버튼·아이콘·색·배치·움직임)을 바꿨으면 `flow-design-principles` 0장·3장 체크리스트로 다시 점검하고 답변에 `디자인 점검: 0 ✅ · 8 ⚠(이유) …` 한 줄로 보고 (작업 전에도 같은 skill을 먼저 연다, 2026-12-07 사용자 지시)
3. 관련 SKILL.md 갱신 (규격이 바뀌었으면 reference 사본도)
4. 앱 코드가 바뀌었으면 버전 올리기: `pubspec.yaml`·`lib/app_version.dart`·`CHANGELOG.md` (`flow-versioning`)
5. 커밋 → 현재 작업 브랜치와 버전 태그(vX.Y.Z)를 `origin`(GitHub `yunytfirst-cell/WebFlow_261108`)에 push. main에 직접 push·병합은 먼저 확인.
6. `python tools/run_app.py`로 앱을 실행해 화면에 띄우고, 무엇을 확인하면 되는지 알려준다.

## Skills (.claude/skills/)

| 작업 | Skill |
| --- | --- |
| 성공의 열쇠·알아차림 리스트, 실행 카운터, 저장·불러오기·새로만들기·폴더 | `flow-list-sidebars` |
| 앱 실행해서 화면에 띄우기 (작업 끝날 때마다) | `flow-run-app` |
| 배포용 실행파일(dist/Flow.exe) 만들기 | `flow-build-exe` |
| 버전 번호·변경 이력(CHANGELOG)·git 태그 | `flow-versioning` |
| 창 크기·위치(모니터보다 작게), 창 제목·최소 크기 | `flow-window` |
| skill 기록 규칙(명령 없어도 저장)·자동 점검 훅 | `flow-skill-record` |
| 집중모드(설정 스위치, 끝장 🎯 → 전체화면 안내, 네온 배경) | `flow-focus-mode` |
| 메인 화면 상단바 컨트롤 아이콘(+ 접기, Daily, 모드, 테마 …)·크기·간격 | `flow-top-bar` |
| 표시 모드(normal·infoBar·timeline·slim·trip), Trip 비행기 창문, 설정 '여행배경' 영상 | `flow-display-modes` |
| UI·UX 디자인 원칙·체크리스트(심플·명확·직관·3번 규칙, 배치·아이콘·컬러·컨셉), 점검 시안(Figma) — 화면을 바꿀 때마다 먼저 | `flow-design-principles` |

맞는 skill이 없으면 새로 만들고 이 표에 추가한다.

## 자동 점검 (.claude/settings.json 훅)

- 요청마다: 위 원칙을 상기시키는 문구를 넣는다 (`.claude/hooks/list-sidebar-reminder.sh`).
- 작업 종료 시: 앱 코드(lib/ windows/ tools/ pubspec.yaml)가 바뀌었는데 .claude/skills가 함께 바뀌지 않았으면 종료를 막는다 (`.claude/hooks/skill-record-guard.sh`, 기록할 게 없으면 커밋 메시지에 `[skill-ok]`).
- 작업 종료 시: 리스트 관련 파일이 바뀌었으면 테스트, reference 사본 일치, SKILL.md 갱신 여부를 검사한다 (`.claude/hooks/list-sidebar-guard.sh`).

## 대용량 데이터 (2026-12-10, 공통 규칙 `C:\AppProject\02.Project\대용량데이터.md`)
- `video_background\trip`는 D:\AppProjectData\01.FlowWork_260201\flow\video_background\trip로 옮기고 그 자리에 연결 폴더(정션)를 남김 — 경로는 그대로 쓰면 됨. 새 데이터 폴더가 1GB를 넘으면 같은 방식으로 D:로 옮긴다. 연결 폴더를 지울 땐 `rmdir`(D: 원본 보존).
