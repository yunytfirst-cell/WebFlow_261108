---
name: flutter-ui-layout
description: 'Design, implement, or review responsive Flutter UI layouts and Material icons. Use for web, desktop, mobile, resizing, overflow, spacing, icon sizing, and accessibility.'
argument-hint: 'Describe the Flutter UI or responsive layout to implement or review.'
---

# Flutter UI Layout

## 목표 원칙 (02.Project 공통, 사용자 지시 2026-12-10) — 원본 `C:\AppProject\02.Project\목표원칙.md`
- 목표: 사용자와 함께 앱·웹을 수익화해 **캐시** 확보 — ①정확한 고객 ②필요한 것·페인포인트 ③경쟁사 잠재고객·틈새 ④틈새 1등 앱 ⑤탁월한 마케팅.
- 찾기로 끝내지 않는다: 만들었을 때 효과를 **수치화**(고객 수·전환율·매출·비용·마진, 근거·가정 표시). **마진 50% 이상이 아니면 만들지 않는다.**
- **공통 규칙(Mother)**: 시작 전 `C:\AppProject\02.Project\Mother\.claude\skills\project-common\SKILL.md`를 읽고 따른다 — 저장 용량 관리(사진·영상·자료 1GB 넘으면 오래된 것부터 D:\AppProjectData\<프로젝트>로, 코드는 안 옮김: `용량정리.py` 실행) 등.

## Highest-Priority Change Control

Before editing, review this Skill, the workspace instructions, and the user's
explicit request. Before finishing, inspect every changed file and diff to
remove changes outside the requested UI/layout scope. Do not mix unrelated
refactors or formatting changes into a layout change.

## Execution Continuity

- For a clearly scoped implementation request, continue through implementation
  and verification without pausing for repeated permission checks on routine,
  non-destructive work.
- Ask only when a material requirement is ambiguous or a safety rule requires
  confirmation; keep all actions within the user's requested scope.

## Responsive Layout Standard

- Treat 360px as the mobile baseline, 768px as the tablet breakpoint, and
  1280px as the desktop breakpoint.
- Prefer `Expanded`, `Flexible`, `Wrap`, `LayoutBuilder`, `MediaQuery`, and
  scrollable parents over fixed dimensions and absolute positioning.
- Test narrow, normal, wide, maximized, restored, and resized states.
- Prevent overflow from long Korean/English text, localization, and larger
  accessibility text. Use wrapping, ellipsis, scrolling, and explicit
  min/max constraints deliberately.
- Keep responsive calculations in the owning widget or a focused layout helper;
  do not duplicate breakpoint logic across unrelated widgets.

## Material Icon Standard

- Prefer Material Icons and use 16, 20, 24, or 32px sizes.
- Keep icon button hit areas at least 44px.
- Use consistent icon meaning and visual weight within a toolbar or action row.
- Add a tooltip or accessible label when an icon's meaning is not obvious.
- Do not use decorative icons as the only source of critical information.

## Flow Sidebar Pattern

- Keep the Awareness and Goal list toggles independently controllable so both
  sidebars can remain visible at the same time.
- Place the Awareness sidebar on the left and the Goal sidebar on the right.
- Open each panel at a default width of 48% of the available width so both
  panels fit side by side without overlapping.
- Use a responsive panel font size derived from the smaller screen dimension,
  clamped to 11-18px, and apply the same scale to titles and input hints.
- Let the panel resize gesture expand a panel past the center up to the full
  screen width, and keep a screen-safe minimum (160px, or 48% when the window
  is narrower) when shrinking.
- When panels overlap, draw the most recently opened, clicked, or resized
  panel on top so its text stays readable. Give each sidebar a stable key so
  reordering them in the Stack does not reset their state.
- Apply sidebar size and stacking rules to both sidebars together.
- Use the same responsive today-execution counter in both sidebars and share
  its records so changes are reflected in either panel.
- In expanded list-item actions, use two rows: up/down arrows in the first row
  directly above add/remove in the second row. Align any additional actions
  in a third column, keeping the text field flexible.

## Verification

1. Run `dart format` on changed Dart files.
2. Run `flutter analyze` on the changed files.
3. Run `flutter test`.
4. Manually check the 360px, 768px, and 1280px widths and a resized desktop
   window for overflow, clipping, unusable controls, and icon alignment.
