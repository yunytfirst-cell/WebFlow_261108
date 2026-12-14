---
name: flow-run-app
description: Flow 앱 작업을 마친 뒤 사용자가 직접 확인할 수 있게 앱(윈도우 데스크톱)을 실행해 화면에 띄운다. 코드 수정·기능 추가·버그 수정이 끝날 때마다 묻지 않고 자동으로 사용한다. "실행해", "화면에 보여줘", "띄워", "확인하게 해줘" 요청에도 사용한다.
---

# Flow 앱 실행해서 화면에 띄우기

사용자가 말하는 "확인할 수 있게 보여줘 / 웹으로 확인"은 **앱을 실제로 실행해서 화면에 띄우라는 뜻**이다. 브라우저 웹 빌드가 아니다.

## 목표 원칙 (02.Project 공통, 사용자 지시 2026-12-10) — 원본 `C:\AppProject\02.Project\목표원칙.md`
- 목표: 사용자와 함께 앱·웹을 수익화해 **캐시** 확보 — ①정확한 고객 ②필요한 것·페인포인트 ③경쟁사 잠재고객·틈새 ④틈새 1등 앱 ⑤탁월한 마케팅.
- 찾기로 끝내지 않는다: 만들었을 때 효과를 **수치화**(고객 수·전환율·매출·비용·마진, 근거·가정 표시). **마진 50% 이상이 아니면 만들지 않는다.**
- **공통 규칙(Mother)**: 시작 전 `C:\AppProject\02.Project\Mother\.claude\skills\project-common\SKILL.md`를 읽고 따른다 — 저장 용량 관리(사진·영상·자료 1GB 넘으면 오래된 것부터 D:\AppProjectData\<프로젝트>로, 코드는 안 옮김: `용량정리.py` 실행) 등.


## 언제

- 앱 코드(lib/, assets/, pubspec.yaml, windows/)를 바꾼 작업이 끝나면 **묻지 말고 항상** 실행한다.
- 순서: `flutter analyze lib test` / `flutter test` 통과 → 관련 스킬 갱신 → 버전 올리기(flow-versioning) → 커밋 → `git push`(현재 작업 브랜치 + 버전 태그, origin) → 앱 실행.
- 띄운 창은 모니터 작업 영역 안에 들어와야 한다(제목줄이 보여서 마우스로 옮길 수 있어야 함). 넘치면 flow-window 규칙을 확인한다.
- 실행 후 창 제목에 `Flow vX.Y.Z`가 새 버전으로 보이는지 확인하라고 알려준다.
- 문서·설정만 바꿨으면 실행하지 않는다.

## 실행 전에 명령한 것부터 확인한다 (2026-11-28 사용자 지시 "실행하기 전 명령한 것에 대해 확인 후 실행해라")

- 앱을 띄우기 **전에** 사용자가 이번에 요청한 동작이 실제로 되는지 먼저 확인한다. analyze/test 통과만으로 끝내지 않는다.
- 확인 방법: 요청한 동작을 직접 재는 **위젯 테스트를 추가**해 (1) 새 코드에서 통과하고 (2) 예전 코드(`git show vX.Y.Z:파일 > 파일` 후 테스트, 끝나면 `git checkout HEAD -- 파일`)에서는 실패하는지 본다. 둘 다 맞아야 "확인했다"고 말한다.
  - 예: 알아차림 스크롤바와 폭 조절 드래그 영역이 겹침(v1.7.6) → `test/auto_layout_test.dart`에서 ListView 오른쪽 10px(스크롤바)과 `resizeLeftRight` MouseRegion이 겹치지 않는지 검사. v1.7.5 코드에서 실패, v1.7.6에서 통과.
- 리스트 사이드바 배치를 바꿨으면 커밋 전에 `flutter test integration_test/identity_snapshot_test.dart -d windows --dart-define=OUT=build/identity_after`(약 1분 30초)로 그림을 찍어 goal_default.png·awareness_default.png를 직접 본다 (2026-11-30, 앱을 조작하지 않고 실제 모양 확인).
- 예전 코드 실패 확인은 **컴파일 오류가 아니라 기대값 때문에** 실패했는지 출력으로 본다(2026-11-30 sed 흉내가 컴파일 오류로 실패 → 다시 확인). 새 파일이 있어 태그 파일로 되돌리면 컴파일이 안 될 때는, 바뀐 한 부분만 지우는 .py로 흉내 낸 뒤 복사본으로 되돌린다. 그림은 파일·날짜·글 있는 상태(`initialFilePath`, `period:`를 바꾼 임시 통합 테스트)와 없는 상태를 둘 다 찍어 글자 잘림을 본다.
- 답변에 "확인: 무엇을 어떻게 확인했는지(테스트 이름, 예전 코드 실패 여부)"를 한 줄로 쓴다. 테스트로 잴 수 없는 것(색·느낌)은 확인하지 못했다고 말한다.
- 사용자가 "실행"만 말해도, 직전 작업이 확인되지 않았으면 확인부터 하고 띄운다.
- 앱이 이미 떠 있는데 "실행"이라고 하면 창이 안 보이는 것일 수 있다. 다시 띄우면서 확인되지 않은 부분을 먼저 확인한다.

## 하는 법

```
python tools/run_app.py              # 릴리스 빌드(약 25초) 후 실행
python tools/run_app.py --skip-build # 빌드 없이 바로 실행
```

- 이미 떠 있는 개발용 Flow(`build\windows\x64\runner\Release\flow.exe`)는 닫고 새로 띄운다. 빌드 중 exe가 잠기는 것을 막기 위해서다. 배포용 `dist\Flow.exe`로 실행 중인 창은 건드리지 않는다.
- `flutter build windows --release`가 exit 1로 실패하면 원인을 찾기 전에 **한 번 그대로 다시 실행**한다. 2026-11-24 첫 실행은 실패했지만 바로 다시 하니 성공했다(닫힌 exe 잠금이 늦게 풀린 것으로 보임). 2026-11-25에도 첫 빌드가 `windows\flutter\ephemeral\cpp_client_wrapper\*.cc: No such file or directory`(C1083)로 실패했고, 다시 실행하자 ephemeral 파일이 새로 생성되며 성공했다. 이 오류도 재시도만 하면 된다. 2026-11-26에도 코드 변경 없이 그냥 실행했을 때 같은 C1083이 첫 빌드에서 났고 재시도로 성공했다(3번째 재발 — 첫 빌드 실패는 정상으로 보고 바로 재시도한다). 두 번째도 실패하면 그때 `flutter build windows --release`의 출력을 직접 본다.
- `'flutter' is not recognized`로 실패하면 Flutter SDK가 없는 것이다(2026-11-29: PATH에는 `C:\flutter\bin`이 있지만 폴더가 사라졌고, 다른 곳에도 flutter.bat 없음). 이때는 `build\windows\x64\runner\Release\flow.exe` 수정 시각이 마지막 앱 커밋보다 늦은지 확인하고 `--skip-build`로 띄운다. 코드 변경을 빌드해야 하면 Flutter를 다시 설치한다(2026-11-29 사용자 선택 "Flutter 설치 후 진행", 약 5분): `git clone --depth 1 -b stable https://github.com/flutter/flutter.git C:/flutter` 뒤 **`.metadata`의 revision(c9a6c48…, Flutter 3.44.2)으로 맞춘다** — `cd C:/flutter && git fetch --depth 1 origin <revision> && git checkout FETCH_HEAD && rm -rf bin/cache` → 프로젝트에서 `flutter pub get`. 최신 stable(3.50.1)을 그대로 쓰면 `material.dart` deprecated 경고 38개가 더 나오고 analysis_options.yaml·pubspec.lock이 바뀐다(되돌리기: `git checkout -- analysis_options.yaml pubspec.lock`). Git Bash에서는 `export PATH="/c/flutter/bin:$PATH"`. (처음부터 revision으로 받으면 clone 한 번을 아낀다.)
- 끝나면 "앱을 화면에 띄웠다"와 무엇을 확인하면 되는지(바뀐 기능, 눌러볼 버튼)를 짧게 알려준다.
- 실행만 했고 내가 직접 조작해 보지 않았으면 그렇다고 말한다.

## 참고

- 배포용 단일 exe는 flow-build-exe 스킬(`python tools/build_exe.py`).
- 웹 빌드(`tools/preview_web.py`)는 사용자가 명시적으로 "브라우저/웹 빌드"를 요청할 때만 쓴다. 웹에서는 저장·불러오기·폴더관리·창 관리·단축키가 동작하지 않는다.

## 도스창(콘솔)이 뜨지 않게 (v1.19.0, 2026-12-14 사용자 지시)
- 확인 결과: 앱은 WIN32(창 전용)라 스스로 콘솔을 만들지 않는다. 실행 50초 동안 flow.exe 아래 프로세스는 `msedgewebview2.exe`뿐(psutil 감시) — 도스창 없음. `main.cpp` 콘솔은 디버거로 실행할 때만.
- 규칙: 메모장·탐색기 등 바깥 프로그램은 **`ExternalApp.open`(lib/services/external_app.dart, detached = 콘솔 없음)으로만** 연다. `test/external_app_test.dart`가 lib의 Process 직접 실행을 막는다.
- 앱 사용 중 도스창이 보이면 Claude가 돌리는 빌드·훅일 수 있다 → 창 제목을 받아 어느 프로그램인지 먼저 확인.
