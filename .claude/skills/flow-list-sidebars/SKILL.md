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

## 이 skill 읽는 법 (2026-12-16 목차 + references로 나눔, 사용자 지시 "skill 목차랑 references로 나눠라 … 앞으로 이 규칙대로")
- 위 내용은 늘 먼저 읽는다. 그다음 **맞는 references 파일만** 연다(다 열지 않음). `reference/`(단수)는 코드 정본 사본, `references/`(복수)는 이 문서 조각이다.
- 공통 규칙 원본: 팀 운영·결정 카드 `C:\AppProject\03.Agents`(skill `team-rules`·`decision-card`) · 02.Project 공통 Mother `project-common`.

| 하려는 일 | 열 파일 (`references/`) | 옛 장 |
|---|---|---|
| 두 리스트가 별개 기능인 규칙, 저장·불러오기·새로 만들기·폴더 | `핵심규칙-저장.md` | 1·2 |
| main.dart 상태 소유, 서비스 파일(정본 사본은 `reference/`) | `상태-서비스.md` | 3·4 |
| 사이드바 화면 규격(두 위젯 공통) | `사이드바-화면규격.md` | 5 |
| 코드 스타일, 반드시 통과할 테스트, 열고 닫는 슬라이드 | `코드스타일-테스트-슬라이드.md` | 6·7·슬라이드 |

## 기록하는 법
- 새 규칙·사용자 지시는 맞는 references 파일에 날짜와 함께. 맞는 파일이 없으면 새로 만들고 위 표에 한 줄.
- 크기: 이 SKILL.md 80줄 이하, references 파일 160줄 이하. 넘으면 주제를 나눈다.
- 훅 `list-sidebar-guard.sh`는 SKILL.md 날짜를 본다 → 규격을 references에서 고쳤어도 이 SKILL.md를 검토 후 저장한다.
