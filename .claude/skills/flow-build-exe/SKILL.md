---
name: flow-build-exe
description: Flow 앱의 윈도우 실행파일(exe)을 만들거나, 빌드·배포·패키징(dist/Flow.exe, Enigma Virtual Box, .evb) 방법을 바꿀 때 먼저 불러온다. "실행파일 만들어", "exe 만들어", "빌드해", "배포 파일" 같은 요청에 사용한다.
---

# Flow 실행파일 만들기

## 목표 원칙 (02.Project 공통, 사용자 지시 2026-12-10) — 원본 `C:\AppProject\02.Project\목표원칙.md`
- 목표: 사용자와 함께 앱·웹을 수익화해 **캐시** 확보 — ①정확한 고객 ②필요한 것·페인포인트 ③경쟁사 잠재고객·틈새 ④틈새 1등 앱 ⑤탁월한 마케팅.
- 찾기로 끝내지 않는다: 만들었을 때 효과를 **수치화**(고객 수·전환율·매출·비용·마진, 근거·가정 표시). **마진 50% 이상이 아니면 만들지 않는다.**
- **공통 규칙(Mother)**: 시작 전 `C:\AppProject\02.Project\Mother\.claude\skills\project-common\SKILL.md`를 읽고 따른다 — 저장 용량 관리(사진·영상·자료 1GB 넘으면 오래된 것부터 D:\AppProjectData\<프로젝트>로, 코드는 안 옮김: `용량정리.py` 실행) 등.

## 하는 법 (이것만 실행한다)

```
python tools/build_exe.py              # 빌드 + 폴더형 + 단일 exe (약 20초)
python tools/build_exe.py --skip-build # 이미 빌드된 결과로 묶기만
python tools/build_exe.py --install    # + 내 문서/FlowApp/Flow/ 폴더형 복사 + 바탕화면 'Flow' 바로가기(→ FlowApp/Flow/flow.exe)
```
사용자는 `tools\build_exe.bat`을 더블클릭해도 된다. 새로 스크립트를 짜거나 예전 `.evb`를 손으로 고치지 않는다.

- **bat 파일 규칙** (2026-11-26 사용자 지적: 더블클릭하자 `'��릭' is not recognized` 오류): 원인은 bat의 한국어 주석이 UTF-8 + LF 줄끝이라 cmd(CP949로 읽음)가 줄을 잘못 나눠 주석 일부를 명령으로 실행한 것. **bat은 ASCII만, CRLF 줄끝**으로 쓴다. `.gitattributes`에 `*.bat text eol=crlf`. 한국어 설명은 py 파일에 둔다.
- **빌드 전 실행 중인 개발용 앱 닫기** (같은 날 지적: `LNK1104: cannot open file ...Release\flow.exe`): 원인은 작업 끝마다 run_app.py로 띄운 `build\...\Release\flow.exe`가 떠 있어 링커가 exe를 덮어쓰지 못한 것. `run_flutter_build()`가 `run_app.close_running()`을 불러 build 폴더 flow.exe만 닫는다(dist\Flow.exe는 그대로). 첫 빌드가 실패하면 **한 번 자동으로 다시** 빌드한다(C1083·잠금 해제 지연, flow-run-app과 같은 현상).
- 검사: 개발용 앱을 띄운 상태에서 `cmd //c "tools\\build_exe.bat < nul"` → `> 실행 중이던 Flow 종료`, 빌드·묶기 성공, 빈 폴더로 복사한 dist\Flow.exe 창 제목 `Flow v1.7.3` (2026-11-26).

## ⚠ 단일 exe(Enigma)에서는 URL 영상(WebView2)이 안 나온다 (2026-12-09, v1.18.3)

- 사용자 요청 "바탕화면 바로가기로 URL 영상 재생되는지 확인" → 단일 `Flow.exe`는 재생 중(일시정지 아이콘)인데 창문이 **검은 화면**, 같은 빌드의 폴더형 `dist/Flow/flow.exe`는 영상이 나옴. 추정 원인: Enigma 가상화(`ShareVirtualSystem True`)가 WebView2 보조 프로세스(msedgewebview2)까지 씌워 그림이 전달되지 않음. 닫은 뒤 접근 거부되는 "Flow" 프로세스 2개가 남기도 했다.
- 사용자 질문 "왜 enigma를 이용하지, VS Code에서 릴리즈 실행파일을 만들지 못하나?" → 답: Flutter 윈도우 릴리즈는 exe 하나가 아니라 **폴더**(flow.exe + dll + data)이고 파일 하나로 만드는 기능이 없다. Enigma는 묶기만 했다. 바로가기로만 쓰면 Enigma가 필요 없다 → 선택 "진행".
- **지금 설치(`--install`) = 폴더형**: `dist/Flow` → `문서/FlowApp/Flow/`(data는 지우고 새로 복사), 바로가기 대상·아이콘 = `FlowApp/Flow/flow.exe`. `dist/Flow.exe`(단일)는 다른 PC에 파일 하나로 옮길 때만 쓴다(URL 모드 안 됨).
- 확인 방법: lnk로 실행 → PrintWindow 캡처 → 재생 버튼을 PostMessage로 누름 → 4초 간격 2장의 유리 영역(300,300~520,600) 밝기 차이 > 0이면 재생 중(폴더형 27.5, 단일 exe 0.0). 예전 단일 설치본 `FlowApp/Flow.exe`는 지우지 않고 남겨 둠(파일 삭제는 확인 필요).

## 바탕화면 바로가기 (`--install`, 2026-12-06 요청 "실행파일 만들고 바로가기 아이콘 바탕화면에 넣기")

- 사용자 선택: 바로가기는 **고정 위치 최신본**을 가리킨다. `dist/Flow.exe` → `GetFolderPath('MyDocuments')/FlowApp/Flow.exe`(지금 `C:/Users/yunyt/OneDrive/문서/FlowApp/Flow.exe`)로 복사하고, 바탕화면(`GetFolderPath('Desktop')` = OneDrive/Desktop)에 `Flow.lnk`(대상·작업 폴더·아이콘 = 설치본 exe)를 만든다. 다음 빌드에서 `--install`하면 같은 파일만 바뀌어 **바로가기를 다시 만들 필요가 없다**. `dist/Flow.exe`를 직접 가리키지 않는 이유: 앱이 켜져 있으면 다음 빌드가 막힌다.
- 설치본이 실행 중이면 그 경로의 프로세스만 닫고 덮어쓴다(개발용 build 앱·바탕화면 옛 exe는 건드리지 않음).
- 문서·바탕화면이 OneDrive로 옮겨져 있으므로 경로를 하드코딩하지 말고 `known_folder()`(PowerShell GetFolderPath)를 쓴다.
- 확인: `(New-Object -ComObject WScript.Shell).CreateShortcut(<lnk>).TargetPath`가 설치본, 설치본 FileVersion = pubspec 버전, `Start-Process <lnk>` → 창 제목 `Flow vX.Y.Z`.
- 실수 기록(2026-12-06, 두 번 반복): 파이썬 heredoc 문자열 치환으로 역슬래시(`\F`, `\U`)가 든 글을 넣다 SyntaxError/치환 불일치로 실패. 앞 명령 실패를 `;`로 넘겨 skill 기록 없이 커밋까지 됨 → **역슬래시가 든 코드·문서 수정은 Edit 도구로 하고, 기록 → 커밋은 `&&`로 잇는다.**
- 버전: tools만 바뀌고 앱 코드(lib) 변경이 없으면 버전을 올리지 않는다.
- **"기존 바로가기 제거하고 업데이트된 아이콘 추가"** (2026-12-07, v1.14.10): 바탕화면에서 Flow를 가리키는 lnk를 먼저 찾아(이름·대상에 flow — 다른 파일 바로가기는 제외) 사용자에게 지울 대상을 보여 확인받는다(파일 삭제) → `python tools/build_exe.py` → `Remove-Item <Desktop>\Flow.lnk` → `python tools/build_exe.py --skip-build --install`(새 lnk) → `ie4uinit.exe -show`(아이콘 캐시) → lnk 대상·설치본 FileVersion 확인. 빌드 두 번 대신 `--install` 한 번이면 빌드+설치가 같이 된다(더 빠름: 지우기 → `--install`).

## 결과물

| 경로 | 설명 |
|---|---|
| `dist\Flow.exe` | 단일 실행파일 (약 16MB). 이 파일 하나로 실행 |
| `dist\Flow\flow.exe` | 폴더형. 같은 폴더의 dll·`data`와 함께 실행 |
| `dist\flow_build.evb` | 매번 새로 만드는 Enigma 설정 (손대지 않음) |

`dist/`, `build/`는 git에 올리지 않는다(.gitignore).

버전: exe 파일 속성(파일 버전)과 창 제목은 `pubspec.yaml` 버전을 따른다. 배포 전에 버전이 올라가 있는지 확인한다(flow-versioning). 결과 보고에 버전을 함께 적는다.

## 스크립트 규칙 (`tools/build_exe.py`)

1. `flutter build windows --release` → `build\windows\x64\runner\Release`.
2. Release를 `dist\Flow`로 복사. `dist\Flow\data`는 지우고 새로 복사한다. Release에 섞인 예전 패키징 파일(`*.evb`, `flow_single*`)은 복사·패키징에서 뺀다. VC++ 런타임(`msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll`)이 없으면 System32에서 복사한다.
3. Enigma 설정(.evb)은 **매번 현재 `dist\Flow` 파일 목록으로 새로 생성**한다. 예전 `dist\flow_single.evb`, `dist\flow_release.evb`는 파일 목록이 옛 빌드에 고정되어 있어 쓰지 않는다. 입력 `dist\Flow\flow.exe`, 출력 `dist\Flow.exe`, 파일 압축 켬, 레지스트리 가상화 끔.
4. `C:\Program Files (x86)\Enigma Virtual Box\enigmavbconsole.exe <evb>`로 묶고, 출력에 `successfully saved`가 없으면 실패로 끝낸다.

## 사용자가 Enigma 창으로 직접 묶은 exe 오류 (2026-11-26 사용자 지적 "단일 실행파일 만들고 폴더 이동 후 실행하면 `Cannot load library audioplayers_windows_plugin.dll` 팝업, 전에는 문제 없었다")

- 원인: 사용자가 Enigma 창에서 `build\windows\x64\runner\Release\enigma.evb`(2026-11-25 저장, 사용자 파일)로 `flow_single.exe`를 만들었다. 이 설정은 ① 파일 목록이 그때 Release 폴더에 고정(예전 `flow_single_*.exe`까지 넣음 — 11-25 결과가 1GB), ② VC++ 런타임(msvcp140·vcruntime140·vcruntime140_1) 없음, ③ 압축 끔. 그런데 11-26 결과는 14.5MB로 flutter_windows.dll·app.so 등 필요한 파일이 실제로는 다 들어가지 않았다. **Release 폴더 안에서 실행하면 빠진 dll을 옆의 진짜 파일로 찾아 문제가 안 보이다가**, 바탕화면으로 옮기면 dll이 없어 팝업이 뜬다("전에는 괜찮았다"의 이유).
- 확인: 두 exe를 빈 폴더로 복사해 실행 → 사용자 `flow_single.exe`는 바로 종료, `dist\Flow.exe`(스크립트)는 창 제목 `Flow v1.7.3`으로 정상.
- 해결: Enigma 창·예전 `.evb`를 쓰지 말고 **`tools\build_exe.bat`(= `python tools/build_exe.py`)의 `dist\Flow.exe`를 옮겨 쓴다**. 스크립트는 매번 현재 `dist\Flow` 목록으로 evb를 새로 만들고 VC++ 런타임도 넣는다.
- 단일 exe 검사는 항상 **빌드 폴더가 아닌 빈 폴더로 복사해서** 실행한다(빌드 폴더에서는 빠진 파일이 가려진다).
- "바탕화면으로 복사해서 실행" 요청: `dist\Flow.exe` → `C:\Users\yunyt\OneDrive\Desktop\Flow-vX.Y.Z.exe`(사용자 파일 `flow_single.exe`를 덮어쓰지 않게 버전 이름). 보고에 **어디서(전체 경로) → 어디로** 복사했는지 둘 다 적는다(2026-11-26 사용자 질문 "어디에서 복사한거지?" — 받는 곳만 적었었음).

## 앱 아이콘 (2026-11-24 사용자 지적 "실행파일 아이콘이 너무 작아 안 보인다, 노란 메모 아이콘처럼 크고 잘 보이게")

- 원인: 예전 아이콘은 어두운 남색 바탕에 얇은 노란 링이라, 작업표시줄·바탕화면 크기에서 검은 동그라미처럼 보였다.
- 지금: `python tools/make_icon.py`가 `windows/runner/resources/app_icon.ico`(16·24·32·48·64·128·256)와 미리보기 `tools/app_icon_preview.png`를 만든다. 칸을 거의 꽉 채우는(여백 1%, 모서리 12%) **노란 그라데이션 사각형** + 진한 남색 굵은 링(위쪽 열림) + 굵은 위쪽 화살표. 16·24px은 링을 빼고 화살표만 더 굵게.
- 아이콘을 손으로 그리지 말고 이 스크립트 값을 고친 뒤 → 미리보기 이미지를 열어 작은 크기까지 확인 → `python tools/build_exe.py`.
- 탐색기가 예전 아이콘을 캐시해 보여주면 `ie4uinit.exe -show`를 실행하거나 exe를 다른 이름으로 복사해 본다.

## GitHub에 올리기 ("실행파일 만들고 github에 저장해라", 2026-11-24)

- exe는 git에 커밋하지 않는다(`dist/`는 .gitignore, 저장소가 커짐). **GitHub Release의 첨부파일**로 올린다. 저장소 `yunytfirst-cell/WebFlow_261108`는 **PUBLIC**이라 누구나 내려받을 수 있다는 점을 보고에 적는다.
- `gh`는 로그인되어 있지 않다(`gh auth status` 실패). git push에 쓰는 저장된 자격증명을 토큰으로 쓴다(화면에 찍지 않는다):
  ```
  export GH_TOKEN=$(printf "protocol=https
host=github.com

" | git credential fill | sed -n 's/^password=//p')
  cp dist/Flow.exe <스크래치>/Flow-vX.Y.Z.exe
  gh release create vX.Y.Z <스크래치>/Flow-vX.Y.Z.exe -R yunytfirst-cell/WebFlow_261108 --target <작업 브랜치> --title "Flow vX.Y.Z" --notes "<CHANGELOG의 그 버전 항목>"
  gh release view vX.Y.Z -R yunytfirst-cell/WebFlow_261108 --json url,assets
  ```
  태그(vX.Y.Z)는 버전 커밋 때 이미 push되어 있어야 한다. 같은 버전 Release가 있으면 `gh release upload vX.Y.Z <파일> --clobber`.
- 기록: v1.3.8 → https://github.com/yunytfirst-cell/WebFlow_261108/releases/tag/v1.3.8 , `Flow-v1.3.8.exe` 17,174,016 bytes (2026-11-24).

## 작업 절차

- 시작 전: 코드 변경이 함께 있으면 `flutter analyze lib test`, `flutter test`가 통과하는지 먼저 확인한다.
- 실행 후: 결과 경로·크기를 보고하고, 실제로 실행해 보지 않았으면 그렇다고 말한다.
- 빌드 후 확인 (2026-11-21부터 매번, PowerShell):
  ```
  (Get-Item dist\Flow.exe).VersionInfo | Select FileVersion, ProductVersion   # pubspec 버전과 같아야 함 (예: 1.2.0+8)
  Start-Process dist\Flow.exe; Get-Process | ? { $_.MainWindowTitle -like 'Flow v*' } | Select Path, MainWindowTitle
  ```
  단일 exe를 실제로 띄워 창 제목 `Flow v<버전>`이 보이면 성공으로 보고한다. 개발용 `build/windows/x64/runner/Release/flow.exe` 창과 함께 떠 있어도 된다.
- 빌드 기록: v1.2.0+8 → `dist\Flow.exe` 16.4MB, 파일 30개 묶음 (2026-11-21).
- 빌드 기록: v1.2.2+10 → `dist\Flow.exe` 16.4MB, 파일 30개, 창 제목 `Flow v1.2.2` 확인 (2026-11-21).
- 빌드 기록: v1.3.8+23 → 새 노란 아이콘, `dist\Flow.exe` (2026-11-24).
- 빌드 기록: v1.3.7+22 → `dist\Flow.exe` 16.4MB, 파일 30개, 창 제목 `Flow v1.3.7` 확인 (2026-11-24). 바탕화면에 사용자가 옮겨 둔 옛 exe(`flow_single_26112103.exe`, v1.2.2)가 함께 떠 있었다 — 건드리지 않고, 새 버전은 `dist\Flow.exe`라고 알려준다.
- 빌드 기록: v1.6.4+34 → `dist\Flow.exe` 16.5MB, 파일 버전 1.6.4+34, 단일 exe 창 제목 `Flow v1.6.4` 확인 (2026-11-25).
- 빌드 기록: v1.7.3+39 → `--skip-build`(run_app 빌드가 마지막 코드 커밋보다 나중), `dist\Flow.exe` 16.5MB, 파일 버전 1.7.3+39, 창 제목 `Flow v1.7.3` 확인 (2026-11-26).
- 빌드 기록: v1.7.5+41 → `--skip-build`, `dist\Flow.exe` 16.5MB(17,268,224 bytes) → 바탕화면 `C:\Users\yunyt\OneDrive\Desktop\Flow-v1.7.5.exe`로 복사, 파일 버전 1.7.5+41, 바탕화면 exe 창 제목 `Flow v1.7.5` 확인 (2026-11-26, 요청 "릴리즈 파일 만들고 복사해서 바탕화면으로" = 위 "바탕화면으로 복사" 절차. 원본 dist\Flow.exe는 그대로 둔다).
- 빌드 기록: v1.7.8+44 → `--skip-build`(Release 18:55:31 > 코드 커밋 18:55:02), `dist\Flow.exe` 16.5MB(17,272,320 bytes), 파일 버전 1.7.8+44, 빈 폴더(`%TEMP%\flowcheck`)로 복사해 창 제목 `Flow v1.7.8` 확인 (2026-11-28, 요청 "릴리스 파일을 만들어라" = dist\Flow.exe 만들기. 바탕화면 복사는 말하지 않아 하지 않음. 코드·skill을 바꾸지 않는 요청이라 이해 확인 질문 없이 바로 실행 — flow-skill-record).
- 빌드 기록: v1.8.0+45 → `--skip-build`(Release 18:30:33 > 코드 커밋 18:29:06), `dist\Flow.exe` 16.6MB(17,362,432 bytes) → `C:\Users\yunyt\OneDrive\Desktop\Flow-v1.8.0.exe`, 파일 버전 1.8.0+45, 바탕화면 exe 창 제목 `Flow v1.8.0` 확인 (2026-11-29, 요청 "릴리즈 파일 만들고 버전 표기, 바탕화면에 복사본 저장" — "버전 표기" = 복사본 파일 이름 `Flow-vX.Y.Z.exe` + 파일 속성 버전·창 제목 확인. 바탕화면에 사용자가 둔 `Flow_20261128.exe`(v1.7.8)가 떠 있었지만 건드리지 않음).
- 빌드 기록: v1.10.0+49 → 전체 빌드, `dist\Flow.exe` 16.6MB(17,362,432 bytes, 파일 31개) → `C:\Users\yunyt\OneDrive\Desktop\Flow-v1.10.0.exe`(SHA-256 같음), 파일 버전 1.10.0+49, 바탕화면 exe 창 제목 `Flow v1.10.0` 확인 (2026-11-30, 요청 "실행파일 릴리스 파일을 만들고 복사본을 바탕 화면에 추가" = dist\Flow.exe + 바탕화면 복사). 크기가 v1.8.0과 똑같아도 이상이 아니다 — 새 빌드인지는 크기가 아니라 파일 버전·창 제목으로 본다.
- 빌드 기록: v1.10.1+50 → `--skip-build`(Release app.so 18:31:34 > 코드 커밋 18:30:59), `dist/Flow.exe` 16.6MB(17,366,528 bytes, 파일 31개) → `C:/Users/yunyt/OneDrive/Desktop/Flow-v1.10.1.exe`(SHA-256 같음), 파일 버전 1.10.1+50, 바탕화면 exe 창 제목 `Flow v1.10.1` 확인 (2026-11-30, 요청 "릴리즈 파일 만들고 바탕화면에 복사본 추가").
- 빌드 기록: v1.13.0+54 → `--skip-build --install`(Release app.so 21:45:00 > 코드 커밋 21:44:30), `dist/Flow.exe` 16.6MB(17,374,720 bytes) → `C:/Users/yunyt/OneDrive/문서/FlowApp/Flow.exe` + 바탕화면 `Flow.lnk`, 파일 버전 1.13.0+54, 바로가기로 실행해 창 제목 `Flow v1.13.0` 확인 (2026-12-06).
- 빌드 기록: v1.15.0+66 → 요청 "실행파일 새로 만들고 바탕화면 기존 바로가기 삭제, 새 바로가기" = 위 '기존 바로가기 제거' 절차. lnk 검색(이름·대상에 flow) 결과 `Flow.lnk`만 해당(`앱상품화_v0_260101.xlsx - 바로 가기.lnk`는 대상이 xlsx라 제외) → 삭제 확인을 계획 확인 질문 하나로 함께 받음 → `Remove-Item` → `--skip-build --install`(Release app.so 15:23:43 > 코드 커밋 15:22:58) → `ie4uinit -show`. 설치본 17,870,336 bytes, 파일 버전 1.15.0+66, 새 lnk로 실행해 창 제목 `Flow v1.15.0` 확인 (2026-12-07, 약 5분).
- 빌드 기록: v1.16.8+75 → 요청 "실행파일 만들고 바탕화면 바로가기 업데이트" = 지우지 않고 `--skip-build --install` 한 번(같은 `Flow.lnk`가 설치본을 가리켜 그대로 최신이 됨, 삭제 확인 불필요). Release app.so 19:23:58 > 코드 커밋 19:23:27. 설치본 17,858,048 bytes, 파일 버전 1.16.8+75, `ie4uinit -show`, lnk로 실행해 창 제목 `Flow v1.16.8` 확인 (2026-12-07, 약 2분).
- 빌드 기록: v1.16.9+76 → 같은 요청 반복, `--skip-build --install`(Release app.so 19:33:35 > 코드 커밋 19:33:04), 설치본 17,858,048 bytes, 파일 버전 1.16.9+76, lnk로 실행해 창 제목 `Flow v1.16.9` 확인 (2026-12-07, 약 1분). 크기가 v1.16.8과 같아도 이상 아님 — 파일 버전·창 제목으로 본다.
- 빌드 기록: v1.16.16+83 → "실행파일 만들고 바탕화면에 업데이트" = `--skip-build --install`(Release app.so 00:22:08 > 코드 커밋 00:21:36), 설치본 17,686,016 bytes, 파일 버전 1.16.16+83, lnk로 실행해 창 제목 `Flow v1.16.16` 확인 (2026-12-08, 약 1분).
- 빌드 기록: v1.17.1+85 → `--skip-build --install`(run_app 빌드 14:51 = 마지막 코드 커밋과 같은 시각, 창 제목 v1.17.1 확인한 빌드), `dist\Flow.exe` 16.9MB, 설치본 FileVersion 1.17.1+85, 바탕화면 `Flow.lnk` → 설치본, `ie4uinit -show`, lnk 실행 창 제목 `Flow v1.17.1` 확인 (2026-12-08). 실행 중이던 run_app 앱(build\Releaselow.exe)은 설치본과 다른 파일이라 설치를 막지 않는다.
- 빌드 기록: v1.17.3+87 → `--skip-build --install`(Release 빌드 18:02:36 > 마지막 코드 커밋 18:02:07), `dist\Flow.exe` 16.9MB, 설치본 FileVersion 1.17.3+87, 바탕화면 `Flow.lnk` → 설치본, `ie4uinit -show`, lnk 실행 창 제목 `Flow v1.17.3` 확인 (2026-12-08).
- 빌드 기록: v1.18.3+91 → "실행파일 만들고, 바로가기 업데이트" = `--skip-build --install`(Release app.so 13:05:07 > 코드 커밋 13:04:26), `dist\Flow.exe` 17.2MB, 설치본 18,042,368 bytes, FileVersion 1.18.3+91, 바탕화면 `Flow.lnk` → 설치본, `ie4uinit -show`, lnk 실행 창 제목 `Flow v1.18.3` 확인 (2026-12-09, 약 2분, 코드 변경 없는 요청이라 확인 질문 없이 바로).
- 빌드 기록: v1.18.5+93 → "실행파일 만들고 바로가기 업데이트" = `--skip-build --install`(Release app.so 11:47:45 > 코드 커밋 11:47:13), 폴더형 설치본 `문서/FlowApp/Flow/flow.exe` FileVersion 1.18.5+93, 바로가기 대상 확인, 바로가기 실행 창 제목 `Flow v1.18.5`, 재생 버튼 → 4초 간격 캡처 유리 영역 차이 47.0(URL 영상 재생) (2026-12-10). 캡처 함정: 첫 캡처가 2578×1398로 다른 창이 잡힌 적이 있다 → 비교 전 두 이미지 크기가 같은지 먼저 본다.
- 빌드 기록: v1.18.6+94 → "실행파일 만들고 바로가기 업데이트" = `--skip-build --install`(Release app.so 12:10:27 > 코드 커밋 12:09:56), 폴더형 설치본 FileVersion 1.18.6+94, 바로가기 대상 = `문서/FlowApp/Flow/flow.exe`, lnk 실행 창 제목 `Flow v1.18.6` 확인 (2026-12-10, 약 2분). `Stop-Process flow`가 다른 flow 프로세스(권한 다름)에서 "액세스 거부"를 내도 설치·실행에는 지장 없다 — 무시하고 창 제목으로 확인.
- 빌드 기록: v1.20.0+96 → "수정사항 진행하고 바탕화면 바로가기 업데이트" = 커밋 → `run_app.py`(Release 새로 빌드) → `--skip-build --install`, FileVersion 1.20.0+96, 바로가기 대상 `문서/FlowApp/Flow/flow.exe`, lnk 실행 창 제목 `Flow v1.20.0` 확인 (2026-12-28, 약 2분). 수정과 바로가기를 한 번에 시키면 run_app 빌드를 재사용해 따로 빌드할 필요 없음.
- 빌드 기록: v1.20.0+96 다시 요청(2026-12-28) → 앱 코드 커밋(14:46:54) 뒤 바뀐 것 없음·Release app.so(14:47:28)가 더 새것 → `--skip-build --install`만(약 1분), FileVersion 1.20.0+96·바로가기 대상·창 제목 `Flow v1.20.0` 확인. 코드가 안 바뀌었으면 설치본도 같은 버전이라는 것을 답에 알린다.
- 빌드 기록: v1.20.1+97(2026-12-28) → run_app 빌드(app.so 15:19:36) > 코드 커밋(15:19:06) → `--skip-build --install`, FileVersion 1.20.1+97·바로가기 대상·창 제목 `Flow v1.20.1` 확인 (약 1분).
- 빌드 기록: v1.21.0+98(2027-01-01) → 코드가 새로 바뀌어 `--install`(전체 빌드), FileVersion 1.21.0+98·바로가기 대상·창 제목 `Flow v1.21.0` 확인. 옛 flow 프로세스 2개가 '액세스 거부'로 안 꺼졌지만 새 창은 정상으로 뜸(끄기 실패는 사용자가 직접 닫음).
- 빌드 기록: v1.21.1+99(2027-01-01) → run_app 빌드(app.so 14:33:57) > 코드 커밋(14:32:54) → `--skip-build --install`, FileVersion 1.21.1+99·바로가기 대상·창 제목 `Flow v1.21.1` 확인 (약 1분). 설치본이 새 빌드인지는 `data\app.so` 해시가 Release와 같은지로도 본다.
- 빠른 방법(2026-11-25): `build/windows/x64/runner/Release/flow.exe` 시각이 마지막 앱 코드 커밋(`git log -1 --format=%cd -- lib pubspec.yaml windows assets`)보다 나중이면 `--skip-build`로 묶기만 한다(작업 끝마다 run_app.py가 이미 릴리스 빌드함). 아니면 그냥 `python tools/build_exe.py`.
- 사용자는 "실행파일들것"처럼 줄여·오타로 요청하기도 한다 → "실행파일 만들 것"으로 보고 묻지 않고 이 절차를 실행한다.
- 버전 확인은 `$v=(Get-Item dist\Flow.exe).VersionInfo; "$($v.FileVersion)"`처럼 문자열로 찍는다(`Select` 표 출력은 줄이 잘려 `1`만 보일 때가 있었음).
- 빌드 방법이 바뀌면 이 문서와 스크립트를 함께 고친다.
