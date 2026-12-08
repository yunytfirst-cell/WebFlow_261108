---
name: flow-versioning
description: Flow 앱 버전 번호(pubspec version, lib/app_version.dart), CHANGELOG.md, git 태그(vX.Y.Z)를 다룬다. 앱 코드를 바꾼 작업을 커밋하기 전에 항상(묻지 않고) 불러와 버전을 올린다. "버전", "버전 정보", "변경 이력", "릴리스", "태그" 요청에도 사용한다.
---

# Flow 버전 관리

사용자 지시(2026-11-21): **버전 정보는 당연히 붙인다.** 앱 코드가 바뀐 커밋마다 버전을 올리고 이력을 남긴다. 묻지 않는다.

## 번호 규칙 `큰.중간.작은+빌드`

| 자리 | 올리는 때 | 올리면 |
|---|---|---|
| 큰 | 화면·데이터 구조를 크게 바꿈 (예전 저장 파일과 안 맞을 수 있음) | 중간·작은을 0으로 |
| 중간 | 사용자가 볼 수 있는 새 기능 | 작은을 0으로 |
| 작은 | 버그 수정, 작은 손질, 문구·스타일 | — |
| +빌드 | 버전을 올릴 때마다 항상 +1 (줄이지 않음) | — |

- 문서·skill·tools만 바꾼 커밋은 버전을 올리지 않는다(앱이 같으므로).
- 한 요청 안에서 커밋이 여러 개여도 버전은 한 번만 올린다. 단, 이미 태그를 push한 뒤 같은 요청에서 다시 고쳤으면 태그를 옮기지 말고(force 금지) 다음 작은 번호로 올린다.

## 버전이 적힌 곳 (넷 다 함께 고친다, v1.17.2부터 버전관리.txt 포함)

1. `pubspec.yaml` → `version: 1.1.1+5`
   - Windows 빌드가 이 값을 `flow.exe` 파일 속성(파일 버전·제품 버전)에 자동으로 넣는다(`windows/runner/Runner.rc`의 FLUTTER_VERSION).
2. `lib/app_version.dart` → `appVersion = '1.1.1'`, `appBuild = 5`
   - 창 제목 `Flow v1.1.1` (`lib/main.dart` WindowOptions.title)
   - 설정 창 왼쪽 아래 `Flow v1.1.1 (빌드 5)` (`lib/widgets/settings_dialog.dart` actions)
   - `appDate = '2026-12-08'` (CHANGELOG 맨 위 날짜와 같게) → `appVersionDateLabel` `v1.17.2_2026-12-08` = 화면 오른쪽 아래 버전 표시 (v1.17.2)
3. `CHANGELOG.md` 맨 위에 새 항목:
   ```
   ## 1.1.1 (+5) — 2026-11-21
   - 사용자가 알아볼 말로 바뀐 점 한 줄씩
   ```

4. 프로젝트 폴더 `버전관리.txt` [최근 수정사항] **맨 위**에 `vX.Y.Z_날짜  제목` + 사용자가 알아볼 쉬운 말 1~3줄(`- `). 

### 버전관리.txt (v1.17.2 사용자 지시 "Cost Calculator 버전관리.txt 구조를 만들고 skill을 참조해서", 원본 규칙 = `09.Cost Calculator_261130/.claude/skills/cost-calculator/references/절차.md`)
- **사용자 메모 파일**(CHANGELOG.md와 별개, 자동 생성·동기화 안 함). 순서: `**머리말**` → `**[수정사항]**`(사용자가 적는 칸, Claude는 글을 고치지 않음) → `**[최근 수정사항]**`(최신 위) → `**[수정진행완료]**`.
- **`**…**` 줄은 수정금지**(머리말·칸 이름·구분선): 형식·글자를 바꾸지 않는다.
- "버전관리 txt 수정사항 해라" → [수정사항] 항목을 계획·확인 후 처리 → 끝나면 그 항목을 글자 그대로 맨 아래 [수정진행완료]로 옮기고 줄 끝에 `→ 완료 vX.Y.Z_날짜`, [최근 수정사항] 맨 위에 새 버전.
- 고치기 전 Read. 메모장이 열려 있으면(`Get-Process notepad`) 제목이 `*버전관리.txt`(저장 안 된 글)인지 보고, 그렇다면 파일을 고치지 말고 사용자가 저장한 뒤 다시 읽어 합친다. 끝나면 "메모장을 닫았다 다시 여세요"라고 알린다(열린 메모장이 저장하면 덮어씀). 메모장은 Claude가 닫지 않는다.
- 앱의 버전 표시를 누르면 `VersionNotes.open()`(`lib/services/version_notes.dart`, 경로 고정 `C:\AppProject\02.Project\01.FlowWork_260201\flow\버전관리.txt` — 설치본은 문서\FlowApp에서 실행되어 프로젝트 폴더를 모름, 사용자 선택) → `explorer /select,경로` → `notepad 경로`.

`test/app_version_test.dart`가 (1)=(2), CHANGELOG 맨 위=현재 버전, 맨 위 날짜=appDate, 버전관리.txt 맨 위 최근 수정사항=`appVersionDateLabel`·칸 순서를 검사한다. 하나만 고치면 `flutter test`가 실패한다.
- **버전을 올린 뒤 반드시 `flutter test` 전체를 다시 돌리고 커밋한다** (2026-11-28 실수: v1.7.6에서 `appVersion`만 바꾸고 `appBuild`를 그대로 둔 채, 올리기 전에 돌린 테스트 결과만 보고 태그까지 push → 다음 요청에서 발견, 태그를 옮기지 않고 1.7.7로 바로잡음). `appVersion`과 `appBuild` 두 줄을 같이 고친다.

## 절차 (앱 코드 변경 작업 끝에)

1. 변경 종류로 다음 번호를 정한다 (위 표).
2. 세 곳을 고친다 → `flutter analyze lib test` / `flutter test`.
3. 커밋 메시지 첫 줄 끝에 버전을 붙인다: `Add version display (v1.1.1)`.
4. 태그를 달고 브랜치와 함께 push한다:
   ```
   git tag -a v1.1.1 -m "Flow 1.1.1"
   git push origin <작업 브랜치> && git push origin v1.1.1
   ```
5. 사용자에게 "이번 버전: v1.1.1"을 알려준다.

## 지난 버전 태그 (이력 복원, 2026-11-21)

| 태그 | 커밋 | 날짜 |
|---|---|---|
| v1.0.0 | 444e6ef | 2026-11-08 |
| v1.0.1 | 8550840 | 2026-11-11 |
| v1.0.2 | 893d63b | 2026-11-12 |
| v1.1.0 | ac13ffe | 2026-11-20 |
| v1.1.1 | ddb7b74 버전 표시 추가 | 2026-11-21 |
| v1.1.2 | 5b57d23 창을 주 모니터 작업 영역에 맞춤 | 2026-11-21 |
| v1.1.3 | 50ac25f 가장 작은 모니터 기준으로 맞춤 | 2026-11-21 |
| v1.2.0 | 제목이 다르면 새 파일로 저장 | 2026-11-21 |
| v1.2.1 | 접기/펼치기 상태를 파일에 저장 | 2026-11-21 |
| v1.2.2 | 접기 버튼 상단, 저장 전 고친 항목도 접힘 유지 | 2026-11-21 |

v1.0.x~v1.1.0의 pubspec은 실제로는 `1.0.0+1`이었다(그때는 버전을 안 올렸음). 태그는 나중에 붙인 것이다.

## main에 합치기 (2026-11-25 사용자 지시 "합쳐서 github에 저장해라")

- main에 합치는 것은 **사용자가 말할 때만** 한다(CLAUDE.md: main 직접 push·병합은 먼저 확인). 사용자가 "main에 합친다"의 뜻을 몰라 물었을 때 설명한 말: main = GitHub 첫 화면·다른 PC에서 받을 때의 대표 최신본, 작업 브랜치 = 고치는 중인 것. 합쳐도 지금 PC의 앱·리스트 파일·태그는 그대로.
- 방법(가장 빠름): main이 작업 브랜치의 조상이면 fast-forward로 그대로 올린다. 병합 커밋·충돌 없음. `gh`는 이 PC에서 로그인 안 되어 있어 PR 방식은 못 씀.
  ```
  git fetch origin
  git merge-base --is-ancestor origin/main HEAD && git push origin HEAD:main
  ```
  조상이 아니면(main에 다른 커밋이 있으면) 멈추고 사용자에게 알린다(force push 금지).
- 2026-11-25: main을 v1.0.0(444e6ef) → v1.6.4(53eb7cb)로 올렸다. 작업은 계속 `feature/sidebar-resize`에서 하고, 사용자가 다시 말하면 같은 방법으로 main을 올린다.

## 실수 기록: appBuild 빠뜨림 (2026-12-06, v1.11.1)

- v1.11.1에서 pubspec `+52`로 올리면서 `lib/app_version.dart`의 `appBuild`(51)를 안 올렸고, 테스트를 **버전 올리기 전에** 돌려서 놓친 채 커밋됐다. 다음 작업(v1.12.0)에서 `app_version_test`가 실패해 발견.
- 규칙: 버전은 **세 곳**(pubspec `X.Y.Z+N`, `appVersion`, `appBuild`)을 함께 바꾸고, **버전을 올린 뒤에** `flutter test test/app_version_test.dart`(또는 전체 테스트)를 돌린 다음 커밋한다.
