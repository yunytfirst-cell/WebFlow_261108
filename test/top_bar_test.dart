import 'package:flow/models/design_theme.dart';
import 'package:flow/widgets/clay_button.dart';
import 'package:flow/widgets/control_column.dart';
import 'package:flow/widgets/dim_when_playing.dart';
import 'package:flutter/gestures.dart';
import 'package:flow/widgets/set_group.dart';
import 'package:flow/widgets/water_fill_button.dart';
import 'package:flow/widgets/daily_schedule_box.dart';
import 'package:flow/widgets/goal_list_sidebar.dart';
import 'package:flow/widgets/goal_title_display.dart';
import 'package:flow/widgets/top_bar.dart';
import 'package:flow/widgets/scaled_area.dart';
import 'package:flow/widgets/full_screen_button.dart';
import 'package:flow/widgets/version_label_button.dart';
import 'package:flow/app_version.dart';
import 'package:flow/widgets/top_bar_ticker.dart';
import 'package:flow/widgets/finish_flag_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 2026-12-07 사용자 지시: 컨트롤 아이콘은 화면 왼쪽 세로 한 줄(맨 위 첫 번째), − 로 접고 펼친다
  testWidgets('컨트롤 아이콘은 왼쪽 세로 줄이고 − 로 접고 펼친다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final mode in ['trip', 'timeline']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: ControlColumn(
                iconSize: ControlColumn.iconSizeFor(const Size(1280, 800)),
                onToggleDisplayMode: () {},
                currentModeName: mode,
                theme: AppThemeData.getTheme(AppThemeMode.values.first),
              ),
            ),
          ),
        ),
      );
      // v1.16.3: 접기 버튼은 맨 아래, 나머지 7개는 같은 간격
      final order = [
        find.byTooltip('Daily 스케줄'),
        find.byTooltip('알아차림'),
        find.byTooltip('모드: ${mode.toUpperCase()}'),
        find.byTooltip(RegExp('^테마')),
        find.byTooltip('메모장'),
        find.byTooltip('끝장 리스트'),
        find.byTooltip('설정'),
        find.byTooltip('컨트롤 접기'),
      ];
      // 위에서 아래로 차례대로, 모두 같은 열(가운데 x 같음)
      final x = tester.getCenter(order.first).dx;
      // v1.16.1 사용자 지시: 8개 모두 같은 크기 원형, 모드 이름 글자 없음
      expect(find.text(mode.toUpperCase()), findsNothing);
      final first = tester.getSize(order.first);
      for (final b in order) {
        expect(tester.getSize(b), first);
        expect(tester.widget<ClayButton>(find.ancestor(of: b, matching: find.byType(ClayButton)).first).isCircle, isTrue);
      }
      expect(first.width, moreOrLessEquals(first.height));
      // 아이콘 7개 사이 간격이 모두 같다 (모드·테마 사이 큰 간격 없음)
      final gaps = [
        for (var i = 1; i < 7; i++)
          tester.getRect(order[i]).top - tester.getRect(order[i - 1]).bottom,
      ];
      for (final g in gaps) {
        expect(g, moreOrLessEquals(gaps.first, epsilon: 0.5));
      }
      // 접기 버튼은 화면(열) 맨 아래
      expect(tester.getRect(order.last).bottom,
          moreOrLessEquals(800 - ControlColumn.iconSizeFor(const Size(1280, 800)) * ControlColumn.edgeGapRatio, epsilon: 1));
      for (var i = 1; i < order.length; i++) {
        expect(tester.getRect(order[i]).top,
            greaterThan(tester.getRect(order[i - 1]).bottom - 0.5),
            reason: '$i');
        expect(tester.getCenter(order[i]).dx, moreOrLessEquals(x, epsilon: 1));
      }
      // 열 폭은 모드 이름과 상관없이 같다
      expect(tester.getSize(find.byType(ControlColumn)).width,
          moreOrLessEquals(ControlColumn.outerWidthFor(
              ControlColumn.iconSizeFor(const Size(1280, 800))), epsilon: 0.5));
      expect(tester.takeException(), isNull);
    }

    // 접어도 − 버튼은 같은 자리·크기 그대로 (2026-11-24 사용자 지적)
    final daily = find.byTooltip('Daily 스케줄');
    final theme = find.byTooltip(RegExp('^테마'));
    final toggleRect = tester.getRect(find.byTooltip('컨트롤 접기'));
    await tester.tap(find.byTooltip('컨트롤 접기'));
    await tester.pump();
    expect(daily.hitTestable(), findsNothing);
    expect(theme.hitTestable(), findsNothing);
    expect(tester.getRect(find.byTooltip('컨트롤 펼치기')), toggleRect);
    await tester.tap(find.byTooltip('컨트롤 펼치기'));
    await tester.pump();
    expect(daily.hitTestable(), findsOneWidget);
    expect(tester.getRect(find.byTooltip('컨트롤 접기')), toggleRect);
  });

  // v1.16.4 사용자 지시: 아이콘은 접기 버튼 바로 위에 모이고, 펼칠 때 아래(설정)부터 차례로 올라오며 나타난다
  testWidgets('펼칠 때 아래에서 위로 차례대로 부드럽게 나타난다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: ControlColumn(
              iconSize: ControlColumn.iconSizeFor(const Size(1280, 800)),
              onToggleDisplayMode: () {},
              currentModeName: 'trip',
              theme: AppThemeData.getTheme(AppThemeMode.values.first),
            ),
          ),
        ),
      ),
    );
    double opacityOf(String tip) => tester
        .widget<Opacity>(find.ancestor(of: find.byTooltip(tip), matching: find.byType(Opacity)).first)
        .opacity;
    // 아이콘 묶음은 접기 버튼 바로 위 (설정 아래 끝 ~ 접기 위 끝 = 간격 하나)
    final gap = ControlColumn.iconSizeFor(const Size(1280, 800)) * ControlColumn.gapRatio;
    expect(
      tester.getRect(find.byTooltip('컨트롤 접기')).top - tester.getRect(find.byTooltip('설정')).bottom,
      moreOrLessEquals(gap, epsilon: 1),
    );
    await tester.tap(find.byTooltip('컨트롤 접기'));
    await tester.pumpAndSettle();
    expect(opacityOf('설정'), 0);
    expect(opacityOf('Daily 스케줄'), 0);

    await tester.tap(find.byTooltip('컨트롤 펼치기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    // 중간: 아래(설정)가 먼저, 위(Daily)는 아직
    expect(opacityOf('설정'), greaterThan(opacityOf('끝장 리스트')));
    expect(opacityOf('끝장 리스트'), greaterThan(opacityOf('Daily 스케줄')));
    expect(opacityOf('Daily 스케줄'), 0);
    // 올라오는 중이라 설정 아이콘이 제자리보다 아래에 있다
    await tester.pumpAndSettle();
    expect(opacityOf('Daily 스케줄'), 1);
    expect(opacityOf('설정'), 1);
    expect(ControlColumn.unfoldDuration, const Duration(milliseconds: 610));

    // 접을 때는 반대로 위(Daily)부터 사라진다
    await tester.tap(find.byTooltip('컨트롤 접기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(opacityOf('Daily 스케줄'), lessThan(opacityOf('설정')));
    await tester.pumpAndSettle();
  });

  // v1.16.5 사용자 지시: 접기 버튼은 오른쪽 하단 버튼 줄(SetGroup)과 수평 가운데 정렬
  testWidgets('접기 버튼 가운데 = 하단 버튼 줄 가운데 높이', (tester) async {
    const screen = Size(800, 900);
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = AppThemeData.getTheme(AppThemeMode.values.first);
    final rowH = SetGroup.heightFor(screen.width, screen.height, SetGroup.tripPlayScale);
    final gap = screen.height * 0.02;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Stack(children: [
          Positioned.fill(
            child: Column(children: [
              const Expanded(child: SizedBox()),
              SetGroup(
                isRunning: false,
                onToggle: () {},
                onReset: () {},
                isAlarmOn: false,
                onToggleSound: () {},
                theme: theme,
                screenMaxHeight: screen.height,
                screenMaxWidth: screen.width,
                playScale: SetGroup.tripPlayScale,
              ),
              SizedBox(height: gap),
            ]),
          ),
          Positioned(
            top: 0,
            left: 0,
            bottom: 0,
            child: ControlColumn(
              iconSize: ControlColumn.iconSizeFor(screen),
              toggleCenterFromBottom: gap + rowH / 2,
              onToggleDisplayMode: () {},
              currentModeName: 'trip',
              theme: theme,
            ),
          ),
        ]),
      ),
    ));
    final toggleY = tester.getCenter(find.byTooltip('컨트롤 접기')).dy;
    final playY = tester.getCenter(find.byType(WaterFillButton)).dy;
    expect(toggleY, moreOrLessEquals(playY, epsilon: 1));
    expect(tester.getRect(find.byType(SetGroup)).height, moreOrLessEquals(rowH, epsilon: 0.5));
    expect(tester.takeException(), isNull);
  });

  // v1.16.6 사용자 지시: 재생하면 펼친 아이콘 줄을 접고, 하단 아이콘(접기 버튼 포함)을 어둡게
  testWidgets('재생이 시작되면 아이콘 줄이 접히고 접기 버튼이 어두워진다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget col(bool playing) => MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: ControlColumn(
                iconSize: ControlColumn.iconSizeFor(const Size(1280, 800)),
                playing: playing,
                onToggleDisplayMode: () {},
                currentModeName: 'trip',
                theme: AppThemeData.getTheme(AppThemeMode.values.first),
              ),
            ),
          ),
        );
    double toggleOpacity() => tester
        .widget<AnimatedOpacity>(find.descendant(of: find.byType(DimWhenPlaying), matching: find.byType(AnimatedOpacity)))
        .opacity;
    await tester.pumpWidget(col(false));
    expect(find.byTooltip('컨트롤 접기'), findsOneWidget);
    expect(toggleOpacity(), 1.0);
    await tester.pumpWidget(col(true));
    await tester.pumpAndSettle();
    expect(find.byTooltip('컨트롤 펼치기'), findsOneWidget);
    expect(find.byTooltip('Daily 스케줄').hitTestable(), findsNothing);
    expect(toggleOpacity(), DimWhenPlaying.dimOpacity);
    // 재생 중에 다시 펼칠 수 있고, 다시 접히지 않는다
    await tester.tap(find.byTooltip('컨트롤 펼치기'));
    await tester.pumpWidget(col(true));
    await tester.pumpAndSettle();
    expect(find.byTooltip('컨트롤 접기'), findsOneWidget);
    // 일시정지하면 원래 밝기
    await tester.pumpWidget(col(false));
    expect(toggleOpacity(), 1.0);
  });

  // v1.16.8 사용자 지시 "플레이 버튼 안쪽에 채워지는 표시는 밝게": 물은 어둡게 하지 않는다
  testWidgets('재생 중 하단 버튼은 어둡고 재생 버튼 안 물은 원래 밝기', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SetGroup(
          isRunning: true,
          onToggle: () {},
          onReset: () {},
          isAlarmOn: true,
          onToggleSound: () {},
          theme: AppThemeData.getTheme(AppThemeMode.values.first),
          screenMaxHeight: 800,
          screenMaxWidth: 450,
          progress: 0.5,
          controlOpacity: DimWhenPlaying.dimOpacity,
        ),
      ),
    ));
    double opacityAbove(Finder f) => tester
        .widget<AnimatedOpacity>(find.ancestor(of: f, matching: find.byType(AnimatedOpacity)).first)
        .opacity;
    expect(opacityAbove(find.byTooltip('초기화')), DimWhenPlaying.dimOpacity);
    expect(opacityAbove(find.byTooltip('사운드 토글')), DimWhenPlaying.dimOpacity);
    expect(opacityAbove(find.byIcon(Icons.pause_circle)), DimWhenPlaying.dimOpacity);
    final water = find.descendant(of: find.byType(WaterFillButton), matching: find.byType(FractionallySizedBox));
    expect(water, findsOneWidget);
    expect(find.ancestor(of: water, matching: find.byType(AnimatedOpacity)), findsNothing);
    expect(find.ancestor(of: water, matching: find.byType(Opacity)), findsNothing);
  });

  testWidgets('DimWhenPlaying: 재생 중 21%, 마우스를 올리면 원래 밝기', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(child: DimWhenPlaying(dim: true, child: SizedBox(width: 50, height: 50))),
    ));
    double op() => tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
    expect(op(), DimWhenPlaying.dimOpacity);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(SizedBox).last));
    await tester.pump();
    expect(op(), 1.0);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(op(), DimWhenPlaying.dimOpacity);
  });

  testWidgets('목표·STEP 바는 같은 폭·크기, Trip(showGoalBars false)이면 없고 높이가 준다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ScrollController();
    addTearDown(controller.dispose);

    Widget bar({bool goals = true, bool daily = false}) => MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: TopBar(
                selectedSubGoal: '',
                sidebarGoals: const [],
                scrollController: controller,
                maxWidth: 1280,
                maxHeight: 800,
                onClose: () {},
                theme: AppThemeData.getTheme(AppThemeMode.values.first),
                currentTime: DateTime(2026, 11, 24, 9),
                showGoalBars: goals,
                showDailyScheduleBox: daily,
              ),
            ),
          ),
        );
    await tester.pumpWidget(bar());
    await tester.pump();
    expect(tester.getTopLeft(find.byType(GoalTitleDisplay)).dy,
        greaterThanOrEqualTo(TopBar.topGap));
    final titleRect = tester.getRect(find.byType(GoalTitleDisplay));
    final tickerRect = tester.getRect(find.byType(TopBarTicker));
    expect(titleRect.left, moreOrLessEquals(tickerRect.left, epsilon: 0.5));
    expect(titleRect.width, moreOrLessEquals(tickerRect.width, epsilon: 0.5));
    expect(titleRect.height, moreOrLessEquals(tickerRect.height, epsilon: 0.5));
    expect(tickerRect.top, greaterThanOrEqualTo(titleRect.bottom));
    expect(tickerRect.bottom,
        lessThanOrEqualTo(tester.getSize(find.byType(TopBar)).height));
    // 2026-11-25 사용자 지시: STEP > 박스 글자는 목표 박스 글자의 2/3
    expect(TopBarTicker.textScale, 2 / 3);
    expect(find.text('ITEM FINISH'), findsNothing);
    final flag = find.byType(FinishFlagIcon);
    expect(flag, findsOneWidget);
    expect(find.text('FINISH'), findsOneWidget);
    expect(tester.getTopRight(flag).dx,
        moreOrLessEquals(tickerRect.right, epsilon: 1));
    final flagBox = tester.getRect(flag);
    expect(flagBox.height, moreOrLessEquals(tickerRect.height * 0.95, epsilon: 0.5));
    expect(flagBox.top + flagBox.height * 0.36,
        moreOrLessEquals(tickerRect.center.dy, epsilon: 0.5));
    expect(flagBox.top, greaterThanOrEqualTo(titleRect.bottom));
    // 과녁 아이콘 = 깃발 크기, "목표>" 글자 = STEP 글자 크기, 박스 오른쪽 끝
    expect(find.text('목표: '), findsNothing);
    final target = find.byWidgetPredicate((w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName == GoalTitleDisplay.iconAsset);
    expect(target, findsOneWidget);
    final targetBox = tester.getRect(target);
    expect(targetBox.height, moreOrLessEquals(flagBox.height, epsilon: 0.5));
    expect(GoalTitleDisplay.label, '목표>');
    final goalFont = tester.widget<GoalTitleDisplay>(find.byType(GoalTitleDisplay)).fontSize;
    expect(tester.widget<Text>(find.text(GoalTitleDisplay.label)).style!.fontSize,
        moreOrLessEquals(goalFont * TopBarTicker.textScale));
    final labelBox = tester.getRect(find.text(GoalTitleDisplay.label));
    expect(labelBox.right, moreOrLessEquals(titleRect.right, epsilon: 1));
    expect(labelBox.left, greaterThan(targetBox.right));
    expect(targetBox.bottom, lessThanOrEqualTo(flagBox.top));
    final fullHeight = tester.getSize(find.byType(TopBar)).height;

    // Trip: 목표·FINISH 없음, 높이는 그만큼 준다
    await tester.pumpWidget(bar(goals: false));
    expect(find.byType(GoalTitleDisplay), findsNothing);
    expect(find.byType(TopBarTicker), findsNothing);
    final tripHeight = tester.getSize(find.byType(TopBar)).height;
    expect(tripHeight, lessThan(fullHeight - tickerRect.height * 2));
    // Daily 박스가 생기면 그만큼 커진다 (오토레이아웃)
    await tester.pumpWidget(bar(goals: false, daily: true));
    expect(tester.getSize(find.byType(TopBar)).height,
        moreOrLessEquals(tripHeight + TopBar.dailyBoxHeight + TopBar.dailyGap));
    expect(tester.takeException(), isNull);
  });

  // Daily 스케줄 표시바는 목표·STEP 바와 같은 폭, 현재 시간은 왼쪽 끝
  // v1.16.9 사용자 지시: 재생 중 Daily 박스 25%, 글자 80%, 마우스 올리면 밝게
  testWidgets('재생 중 Daily 박스는 바탕 12%·글자 80%, 마우스를 올리면 원래 밝기', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final theme = AppThemeData.getTheme(AppThemeMode.values.first);
    Widget bar(bool playing) => MaterialApp(
          home: Scaffold(
            body: TopBar(
              selectedSubGoal: '',
              sidebarGoals: const [],
              scrollController: controller,
              maxWidth: 1280,
              maxHeight: 800,
              onClose: () {},
              theme: theme,
              currentTime: DateTime(2026, 11, 24, 9, 5),
              showDailyScheduleBox: true,
              dailySchedule: List.filled(27, '운동'),
              playing: playing,
            ),
          ),
        );
    double boxAlpha() => (tester
            .widget<Container>(find.descendant(of: find.byType(DailyScheduleBox), matching: find.byType(Container)).first)
            .decoration as BoxDecoration)
        .color!
        .a;
    double textAlpha() => tester.widget<Text>(find.text('09:05')).style!.color!.a;
    final baseBox = theme.primaryColor.withValues(alpha: 0.35).a;

    await tester.pumpWidget(bar(false));
    expect(boxAlpha(), closeTo(baseBox, 0.01));
    expect(textAlpha(), closeTo(1, 0.01));
    // v1.18.4 사용자 지시 "Daily 숫자·글자 글래스 투명 스타일": 시계·시작/끝 시간·일정 글이 유리 가림막 안
    final masks = tester.widgetList<ShaderMask>(
      find.descendant(of: find.byType(DailyScheduleBox), matching: find.byType(ShaderMask)),
    );
    expect(masks.where((m) => m.blendMode == BlendMode.dstIn).length, 4, reason: '시계 1 + 시간 2 + 일정 1');
    expect(tester.widget<Text>(find.text('09:05')).style!.shadows, isNotEmpty);

    await tester.pumpWidget(bar(true));
    await tester.pumpAndSettle();
    expect(boxAlpha(), closeTo(baseBox * DailyScheduleBox.playingBoxOpacity, 0.01));
    expect(textAlpha(), closeTo(DailyScheduleBox.playingTextOpacity, 0.01));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(DailyScheduleBox)));
    await tester.pumpAndSettle();
    expect(boxAlpha(), closeTo(baseBox, 0.01));
    expect(textAlpha(), closeTo(1, 0.01));
  });

  testWidgets('Daily 스케줄 표시바 정렬과 현재 시간 위치', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TopBar(
            selectedSubGoal: '',
            sidebarGoals: const [],
            scrollController: controller,
            maxWidth: 1280,
            maxHeight: 800,
            onClose: () {},
            theme: AppThemeData.getTheme(AppThemeMode.values.first),
            currentTime: DateTime(2026, 11, 24, 9, 5),
            showDailyScheduleBox: true,
            dailySchedule: List.filled(27, '운동'),
          ),
        ),
      ),
    );
    await tester.pump();

    final box = find.byType(DailyScheduleBox);
    // Daily 박스 = 목표·STEP 바와 같은 왼쪽·오른쪽 끝, 그 위에 있다
    final ticker = tester.getRect(find.byType(TopBarTicker));
    expect(tester.getTopLeft(box).dx, moreOrLessEquals(ticker.left, epsilon: 1));
    expect(tester.getTopRight(box).dx, moreOrLessEquals(ticker.right, epsilon: 1));
    expect(tester.getBottomLeft(box).dy,
        lessThanOrEqualTo(tester.getRect(find.byType(GoalTitleDisplay)).top));
    final timeX = tester.getTopLeft(find.text('09:05')).dx;
    // 시계 아이콘·감싸는 박스 없음, 색 칸은 박스 왼쪽 끝에서 시작
    expect(find.byIcon(Icons.access_time_filled), findsNothing);
    expect(find.byIcon(Icons.schedule_rounded), findsNothing);
    final timeCell = find.ancestor(
      of: find.text('09:05'),
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.color != null,
      ),
    );
    expect(
      tester.getTopLeft(timeCell.first).dx,
      moreOrLessEquals(tester.getTopLeft(box).dx, epsilon: 0.5),
    );
    expect(
      tester.getTopRight(timeCell.first).dx,
      greaterThan(tester.getTopRight(find.text('09:05')).dx),
    );
    expect(timeX, lessThan(tester.getTopLeft(find.text('운동')).dx));
    // 2026-11-26 사용자 지시: 같은 글이 이어지는 시간의 시작(위)·끝(아래) 2줄
    final start = tester.getRect(find.text('00:00'));
    final end = tester.getRect(find.text('27:00'));
    expect(end.top, greaterThanOrEqualTo(start.bottom - 0.5));
    expect(start.left, moreOrLessEquals(end.left, epsilon: 1));
    expect(start.left, greaterThan(tester.getTopRight(find.text('09:05')).dx));
    expect(tester.takeException(), isNull);
  });

  // 2026-11-25 사용자 지시: 🎯(메인 화면으로 보내기)를 누르면 과녁·FINISH 아이콘이 표시할 글과 함께
  // 오른쪽에서 왼쪽으로 서서히 움직인다. 누르기 전에는 글이 보이지 않는다.
  testWidgets('🎯로 보내면 아이콘이 글과 함께 왼쪽으로 움직인다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final goals = [GoalItem(text: '첫 단계')];

    Widget bar(String selected) => MaterialApp(
          home: Scaffold(
            body: TopBar(
              selectedSubGoal: selected,
              sidebarGoals: goals,
              sidebarTitle: '오늘 목표',
              scrollController: controller,
              maxWidth: 1280,
              maxHeight: 800,
              onClose: () {},
              theme: AppThemeData.getTheme(AppThemeMode.values.first),
              currentTime: DateTime(2026, 11, 25, 9),
            ),
          ),
        );
    final flag = find.byType(FinishFlagIcon);
    final target = find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == GoalTitleDisplay.iconAsset,
    );
    final ticker = find.byType(TopBarTicker);
    final goalBox = find.byType(GoalTitleDisplay);
    final step = find.textContaining('STEP > 1.');
    final title = find.text('오늘 목표');

    await tester.pumpWidget(bar(''));
    await tester.pump();
    // 보내기 전: 두 아이콘 모두 오른쪽 끝, 글은 박스 밖(오른쪽)에 숨어 있다
    expect(tester.getTopRight(flag).dx,
        moreOrLessEquals(tester.getTopRight(ticker).dx, epsilon: 1));
    // 2026-11-26: 과녁 아이콘 바로 뒤 "목표" 글자가 오른쪽 끝에 붙는다
    final label = find.text(GoalTitleDisplay.label);
    expect(tester.getTopRight(label).dx,
        moreOrLessEquals(tester.getTopRight(goalBox).dx, epsilon: 1));
    expect(tester.getTopLeft(label).dx,
        greaterThan(tester.getTopRight(target).dx));
    expect(tester.getTopLeft(step).dx,
        greaterThanOrEqualTo(tester.getTopRight(ticker).dx));
    expect(tester.getTopLeft(title).dx,
        greaterThanOrEqualTo(tester.getTopRight(goalBox).dx));
    final flagStart = tester.getTopLeft(flag).dx;

    // 🎯로 보냄 → 중간에는 움직이는 중(서서히)
    await tester.pumpWidget(bar('첫 단계'));
    await tester.pump(TopBarTicker.slideDuration ~/ 2);
    final flagMid = tester.getTopLeft(flag).dx;
    expect(flagMid, lessThan(flagStart - 1));
    expect(flagMid, greaterThan(tester.getTopLeft(ticker).dx + 1));
    // 글은 아이콘 바로 오른쪽에 붙어 함께 움직인다
    expect(tester.getTopLeft(step).dx, greaterThan(tester.getTopRight(flag).dx));
    expect(tester.getTopLeft(step).dx - tester.getTopRight(flag).dx, lessThan(20));

    await tester.pumpAndSettle();
    // 목표 글은 좌우만 잘리고 위아래는 잘리지 않는다(맑은 고딕 글자 아래 잘림 방지)
    final clip = tester.widget<ClipRect>(
      find.ancestor(of: title, matching: find.byType(ClipRect)).first,
    );
    expect(clip.clipper, isA<HorizontalOnlyClipper>());
    final goalRect = tester.getRect(goalBox);
    final clipRect = const HorizontalOnlyClipper().getClip(goalRect.size);
    expect(clipRect.top, lessThan(0));
    expect(clipRect.bottom, greaterThan(goalRect.height));
    await tester.pumpAndSettle();
    // 2026-11-25 사용자 지시 "아이콘 위치만 변경해 글자 가운데에 맞춤". 실제 글꼴 위치는
    // integration_test/top_bar_center_test.dart(-d windows)가 픽셀로 잰다. 여기서는 배치 값만 본다.
    final stepMid = tester.getCenter(ticker).dy;
    final flagRect = tester.getRect(flag);
    expect(flagRect.top + flagRect.height * 0.36,
        moreOrLessEquals(stepMid, epsilon: 0.5));
    final goalRect2 = tester.getRect(goalBox);
    expect(
      tester.getCenter(target).dy,
      moreOrLessEquals(
        goalRect2.center.dy + goalRect2.height * GoalTitleDisplay.iconDropRatio,
        epsilon: 0.5,
      ),
    );
    // 끝나면 두 아이콘 모두 왼쪽 끝, 글은 아이콘 오른쪽에 보인다
    expect(tester.getTopLeft(flag).dx,
        moreOrLessEquals(tester.getTopLeft(ticker).dx, epsilon: 1));
    expect(tester.getTopLeft(target).dx,
        moreOrLessEquals(tester.getTopLeft(goalBox).dx, epsilon: 1));
    expect(tester.getTopLeft(step).dx, greaterThan(tester.getTopRight(flag).dx));
    expect(tester.getTopLeft(step).dx, lessThan(tester.getTopRight(ticker).dx));
    expect(tester.getTopLeft(title).dx, greaterThan(tester.getTopRight(target).dx));
    expect(tester.getTopLeft(title).dx, lessThan(tester.getTopRight(goalBox).dx));

    // 닫으면(선택 해제) 다시 오른쪽으로 돌아간다
    await tester.pumpWidget(bar(''));
    await tester.pumpAndSettle();
    expect(tester.getTopRight(flag).dx,
        moreOrLessEquals(tester.getTopRight(ticker).dx, epsilon: 1));
    expect(tester.takeException(), isNull);
  });

  // v1.17.0 사용자 지시 "좌측 열기닫기 아이콘 수직 중앙은 스케줄 끝단과 일치" (선택: 버튼 세로선 = 박스 왼쪽 끝)
  testWidgets('왼쪽 아이콘 줄 가운데 x = 화면의 Daily 박스 왼쪽 끝', (tester) async {
    for (final screen in [const Size(800, 900), const Size(1600, 900), const Size(500, 700)]) {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final theme = AppThemeData.getTheme(AppThemeMode.values.first);
      final colW = ControlColumn.outerWidthFor(ControlColumn.iconSizeFor(screen));
      final left = TopBar.dailyLeftFor(screen.width, colW);
      final barMax = (screen.width - colW) / TopBar.displayScale;
      // main.dart와 같은 배치: 표시부는 아이콘 줄 폭만큼 옆에서 2/3로 줄고, 아이콘 줄은 계산한 left에
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Stack(children: [
            Positioned.fill(
              child: Column(children: [
                Padding(
                  padding: EdgeInsets.only(left: colW),
                  child: ScaledArea(
                    scale: TopBar.displayScale,
                    unscaledHeight: TopBar.heightFor(barMax, screen.height, showDailyScheduleBox: true, showGoalBars: false),
                    child: TopBar(
                      selectedSubGoal: '',
                      sidebarGoals: const [],
                      scrollController: controller,
                      maxWidth: barMax,
                      maxHeight: screen.height,
                      onClose: () {},
                      theme: theme,
                      currentTime: DateTime(2026, 12, 8, 9),
                      showGoalBars: false,
                      showDailyScheduleBox: true,
                    ),
                  ),
                ),
              ]),
            ),
            Positioned(
              top: 0,
              left: left - colW / 2,
              bottom: 0,
              child: ControlColumn(
                iconSize: ControlColumn.iconSizeFor(screen),
                onToggleDisplayMode: () {},
                currentModeName: 'trip',
                theme: theme,
              ),
            ),
            // v1.17.1: 오른쪽 아래 전체 화면 버튼 가운데 x = Daily 박스 오른쪽 끝
            Positioned(
              left: TopBar.dailyRightFor(screen.width, colW) - ControlColumn.iconSizeFor(screen) / 2,
              bottom: 0,
              child: FullScreenButton(
                fullScreen: false,
                playing: false,
                size: ControlColumn.iconSizeFor(screen),
                theme: theme,
                onPressed: () {},
              ),
            ),
          ]),
        ),
      ));
      final boxLeft = tester.getRect(find.byType(DailyScheduleBox)).left;
      final toggleX = tester.getCenter(find.byTooltip('컨트롤 접기')).dx;
      expect(left, moreOrLessEquals(boxLeft, epsilon: 0.5), reason: '$screen');
      expect(toggleX, moreOrLessEquals(boxLeft, epsilon: 0.5), reason: '$screen');
      final boxRight = tester.getRect(find.byType(DailyScheduleBox)).right;
      expect(tester.getCenter(find.byTooltip(FullScreenButton.enterTooltip)).dx,
          moreOrLessEquals(boxRight, epsilon: 0.5), reason: '$screen');
      expect(tester.takeException(), isNull);
    }
  });

  // v1.17.0 사용자 지시 "Daily 시계 ':' 깜빡이게": 짝수 초 보임, 홀수 초 투명 (숫자 자리는 그대로)
  testWidgets('Daily 시계 콜론은 1초마다 깜빡인다', (tester) async {
    final theme = AppThemeData.getTheme(AppThemeMode.values.first);
    Future<Color?> colonAt(int second) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DailyScheduleBox(
            schedule24h: List.filled(27, ''),
            currentTime: DateTime(2026, 12, 8, 9, 5, second),
            theme: theme,
            onClose: () {},
            width: 600,
          ),
        ),
      ));
      final rich = tester.widget<Text>(find.byKey(const ValueKey('dailyClock')));
      final spans = (rich.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.map((x) => x.text).join(), '09:05');
      return spans[1].style?.color;
    }

    expect(await colonAt(10), isNot(Colors.transparent));
    expect(await colonAt(11), Colors.transparent);
    expect(DailyScheduleBox.colonVisibleAt(DateTime(2026, 1, 1, 0, 0, 2)), isTrue);
  });

  // v1.17.0 사용자 지적 "테마를 고를 때 다크를 제외하고 하단 플레이 버튼 아이콘이 사라진다"
  testWidgets('재생 중(흐림) 재생 아이콘은 어느 테마에서도 밝은 색', (tester) async {
    for (final mode in AppThemeMode.values) {
      final theme = AppThemeData.getTheme(mode);
      Future<Color?> iconColor(double opacity) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: SetGroup(
              isRunning: true,
              onToggle: () {},
              onReset: () {},
              isAlarmOn: true,
              onToggleSound: () {},
              theme: theme,
              screenMaxHeight: 900,
              screenMaxWidth: 800,
              controlOpacity: opacity,
            ),
          ),
        ));
        return tester
            .widget<Icon>(find.descendant(of: find.byType(WaterFillButton), matching: find.byIcon(Icons.pause_circle)))
            .color;
      }

      expect((await iconColor(DimWhenPlaying.dimOpacity))!.computeLuminance(), greaterThan(0.8), reason: theme.name);
      expect(await iconColor(1.0), theme.textColor, reason: theme.name); // 밝을 때는 테마 글자색 그대로
    }
  });

  testWidgets('전체 화면 버튼: 꺼져 있으면 ⛶ 켜기, 켜져 있으면 끝내기 아이콘, 재생 중엔 흐림', (tester) async {
    final theme = AppThemeData.getTheme(AppThemeMode.values.first);
    var pressed = 0;
    Future<void> pump(bool full, bool playing) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Center(
              child: FullScreenButton(
                fullScreen: full,
                playing: playing,
                size: 40,
                theme: theme,
                onPressed: () => pressed++,
              ),
            ),
          ),
        ));
    await pump(false, false);
    expect(find.byIcon(Icons.fullscreen), findsOneWidget);
    await tester.tap(find.byTooltip(FullScreenButton.enterTooltip));
    expect(pressed, 1);
    await pump(true, true);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.fullscreen_exit), findsOneWidget);
    expect(find.byTooltip(FullScreenButton.exitTooltip), findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity, DimWhenPlaying.dimOpacity);
  });

  testWidgets('버전 표시: v번호_날짜, 누르면 onPressed, 재생 중엔 흐림, 밝은 글자색 (v1.17.2)', (tester) async {
    var pressed = 0;
    Future<void> pump(bool playing) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Center(
              child: VersionLabelButton(playing: playing, fontSize: 12, onPressed: () => pressed++),
            ),
          ),
        ));
    await pump(false);
    expect(find.text(appVersionDateLabel), findsOneWidget);
    expect(RegExp(r'^v\d+\.\d+\.\d+_\d{4}-\d{2}-\d{2}$').hasMatch(appVersionDateLabel), isTrue);
    await tester.tap(find.byKey(const ValueKey('versionLabel')));
    expect(pressed, 1);
    expect(VersionLabelButton.textColor.computeLuminance(), greaterThan(0.3)); // 검정 바탕에서 보임
    expect(VersionLabelButton.fontSizeFor(20), 11.0); // 최소 11px
    await pump(true);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity, DimWhenPlaying.dimOpacity);
  });
}

