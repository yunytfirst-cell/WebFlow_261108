// Flow 앱 버전. pubspec.yaml의 `version: <appVersion>+<appBuild>`와 항상 같아야 한다.
// (test/app_version_test.dart가 검사한다. 올리는 규칙은 .claude/skills/flow-versioning)
const String appVersion = '1.17.2';
const int appBuild = 86;

/// 이 버전을 만든 날짜 = CHANGELOG.md 맨 위 `## 버전 (+빌드) — 날짜`의 날짜 (버전을 올릴 때 함께 바꾼다).
const String appDate = '2026-12-08';

/// 화면에 보이는 버전 글자 (창 제목, 설정 창).
const String appVersionLabel = 'v$appVersion';

/// 화면 오른쪽 아래 버전 표시 (v1.17.2, 버전관리.txt [최근 수정사항]의 머리 글자와 같은 모양).
const String appVersionDateLabel = 'v${appVersion}_$appDate';
