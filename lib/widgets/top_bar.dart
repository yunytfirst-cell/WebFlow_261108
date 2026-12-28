import 'package:flutter/material.dart';
import 'deep_think_text.dart';
import 'list_sidebar.dart';
import '../models/design_theme.dart';
import 'top_bar_ticker.dart';
import 'goal_title_display.dart';
import 'daily_schedule_box.dart';
import 'dim_when_playing.dart';

/// 메인 화면 위쪽 표시부: Daily 스케줄 박스 → 목표 박스 → STEP(티커) 박스를 위에서부터 쌓는다.
/// 2026-12-07 사용자 지시: 컨트롤 아이콘은 왼쪽 세로 줄(ControlColumn)로 옮겼다.
/// 이 위젯은 그 오른쪽 화면 폭을 쓰고, 보이는 것만큼만 높이를 차지한다(오토레이아웃):
/// Daily 박스가 없으면 그만큼, Trip 모드(showGoalBars false)면 목표·STEP 줄만큼 줄어든다.
class TopBar extends StatefulWidget implements PreferredSizeWidget {
  final String selectedSubGoal;
  final List<ListSidebarItem> sidebarGoals; // 메인에 보낸 항목이 속한 리스트(끝장 또는 알아차림)
  final ScrollController scrollController;
  final double maxWidth;
  final double maxHeight;
  final VoidCallback onClose;
  final AppThemeData theme;
  final String sidebarTitle;

  /// 목표·STEP(FINISH) 2줄을 그릴지. Trip 모드는 false (2026-12-07 사용자 지시).
  final bool showGoalBars;

  // Daily Schedule Box 관련 속성
  final bool showDailyScheduleBox;
  final List<String> dailySchedule;
  final DateTime currentTime;
  final VoidCallback? onCloseDailyScheduleBox;
  final VoidCallback? onOpenDailyScheduleEditor;

  /// 재생 중인지. 재생 중엔 Daily 박스를 어둡게(마우스 올리면 밝게, v1.16.9).
  final bool playing;

  const TopBar({
    super.key,
    required this.selectedSubGoal,
    required this.sidebarGoals,
    required this.scrollController,
    required this.maxWidth,
    required this.maxHeight,
    required this.onClose,
    required this.theme,
    this.sidebarTitle = "오늘의 스케줄",
    this.showGoalBars = true,
    this.showDailyScheduleBox = false,
    this.dailySchedule = const [],
    required this.currentTime,
    this.onCloseDailyScheduleBox,
    this.onOpenDailyScheduleEditor,
    this.playing = false,
    this.showDeepThink = false,
  });

  /// Daily 박스 아래 '2027 Deep Think 3Hour' 줄 (v1.20.0, Trip 모드)
  final bool showDeepThink;

  /// 그 줄 높이·글자 크기·아래 간격
  static const double deepThinkHeight = 34.0;
  static const double deepThinkFontSize = 24.0;
  static const double deepThinkGap = 10.0;

  @override
  State<TopBar> createState() => _TopBarState();

  /// 맨 위 여백 (2026-11-24 사용자 지적 "위 끝에 붙어 보기 불편").
  static const double topGap = 24.0;

  /// 2026-12-07 사용자 지시 "상부 표시부 2/3로 축소" (모든 모드). main.dart가 ScaledArea로
  /// TopBar 전체를 이 배율로 줄여 그린다.
  static const double displayScale = 2 / 3;

  /// Daily 박스 높이(DailyScheduleBox 76)와 그 아래 간격
  static const double dailyBoxHeight = 76.0;
  static const double dailyGap = 12.0;

  /// 목표 박스와 STEP 박스 사이 간격
  static const double goalTickerGap = 10.0;

  /// 맨 아래 여백
  static const double bottomGap = 8.0;

  /// 바(Daily·목표·STEP) 좌우 여백, 최대 폭
  static const double sideInset = 12.0;
  static const double maxBarWidth = 900.0;

  static double barWidthFor(double maxWidth) =>
      (maxWidth - sideInset * 2).clamp(120.0, maxBarWidth);

  /// 화면에 보이는 Daily 박스 왼쪽 끝 x (상부 표시부를 담은 영역 기준).
  /// 표시부는 [leftInset] 옆에서 [displayScale]로 줄어 왼쪽 위에 붙고, 바는 그 안 가운데에 놓인다.
  /// v1.17.0: 왼쪽 컨트롤 아이콘 줄 가운데를 이 x에 맞춘다.
  static double dailyLeftFor(double areaWidth, double leftInset) {
    final double maxWidth = (areaWidth - leftInset) / displayScale;
    return leftInset + (maxWidth - barWidthFor(maxWidth)) / 2 * displayScale;
  }

  /// 화면에 보이는 Daily 박스 오른쪽 끝 x. v1.17.1: 오른쪽 아래 전체 화면 버튼 가운데를 이 x에 맞춘다.
  static double dailyRightFor(double areaWidth, double leftInset) {
    final double maxWidth = (areaWidth - leftInset) / displayScale;
    return dailyLeftFor(areaWidth, leftInset) +
        barWidthFor(maxWidth) * displayScale;
  }

  /// 목표·STEP 글자 크기 (예전 규칙 그대로: 창 크기 기준 값, 바 폭이 좁으면 폭×0.045, 최소 11).
  static double tickerFontSizeFor(double maxWidth, double maxHeight) {
    final double containerHeight = (maxHeight * 0.2)
        .clamp(60.0, 120.0)
        .floorToDouble();
    final double containerWidth = (maxWidth - 40)
        .clamp(200.0, 800.0)
        .floorToDouble();
    final double refSize = containerWidth < containerHeight
        ? containerWidth
        : containerHeight;
    final double base = refSize * 0.55 * 0.35;
    return (barWidthFor(maxWidth) * 0.045).clamp(11.0, base);
  }

  /// 목표·STEP 줄 하나의 높이 (글자 × 1.5)
  static double tickerBarHeightFor(double maxWidth, double maxHeight) =>
      tickerFontSizeFor(maxWidth, maxHeight) * 1.5;

  /// 줄이기 전 TopBar 높이. 보이는 것만 더한다.
  static double heightFor(
    double maxWidth,
    double maxHeight, {
    required bool showDailyScheduleBox,
    bool showGoalBars = true,
    bool showDeepThink = false,
  }) {
    final double bar = tickerBarHeightFor(maxWidth, maxHeight);
    return topGap +
        (showDailyScheduleBox ? dailyBoxHeight + dailyGap : 0.0) +
        (showDeepThink ? deepThinkHeight + deepThinkGap : 0.0) +
        (showGoalBars ? bar * 2 + goalTickerGap : 0.0) +
        bottomGap;
  }

  @override
  Size get preferredSize => Size.fromHeight(
    heightFor(
      maxWidth,
      maxHeight,
      showDailyScheduleBox: showDailyScheduleBox,
      showGoalBars: showGoalBars,
      showDeepThink: showDeepThink,
    ),
  );
}

class _TopBarState extends State<TopBar> {
  int _currIndex = 0;
  bool _showInitialMessage = true;
  List<Map<String, dynamic>>? _cachedFlattenedLines;

  double _getTickerFontSize() =>
      TopBar.tickerFontSizeFor(widget.maxWidth, widget.maxHeight);
  double _getTickerBarHeight() =>
      TopBar.tickerBarHeightFor(widget.maxWidth, widget.maxHeight);

  void _updateFlattenedLines() {
    List<Map<String, dynamic>> lines = [];
    for (int i = 0; i < widget.sidebarGoals.length; i++) {
      final goal = widget.sidebarGoals[i];
      final splitText = goal.text.trim().split('\n');
      for (int j = 0; j < splitText.length; j++) {
        if (splitText[j].trim().isEmpty) continue;
        lines.add({
          'mainIdx': i + 1,
          'subIdx': splitText.length > 1 ? j + 1 : null,
          'text': splitText[j].trim(),
          'fullOriginal': goal.text.trim(),
        });
      }
    }
    _cachedFlattenedLines = lines;
  }

  List<Map<String, dynamic>> get _flattenedLines {
    if (_cachedFlattenedLines == null) _updateFlattenedLines();
    return _cachedFlattenedLines!;
  }

  @override
  void initState() {
    super.initState();
    _updateFlattenedLines();
    _updateIndexFromSelected(forceShowList: false);
  }

  @override
  void didUpdateWidget(TopBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sidebarGoals != widget.sidebarGoals) {
      setState(() => _updateFlattenedLines());
    }
    if (oldWidget.selectedSubGoal != widget.selectedSubGoal) {
      _updateIndexFromSelected(
        forceShowList: widget.selectedSubGoal.isNotEmpty,
      );
    }
    if (oldWidget.maxHeight != widget.maxHeight ||
        oldWidget.maxWidth != widget.maxWidth) {
      _scrollToIndex();
    }
  }

  void _updateIndexFromSelected({bool forceShowList = true}) {
    _updateFlattenedLines();
    final lines = _flattenedLines;
    if (widget.selectedSubGoal.isEmpty) {
      setState(() => _showInitialMessage = true);
      return;
    }
    final searchTerm = widget.selectedSubGoal
        .replaceAll('...', '')
        .trim()
        .toLowerCase();
    int idx = lines.indexWhere((l) {
      final fullText = l['fullOriginal'].toString().toLowerCase();
      final lineText = l['text'].toString().toLowerCase();
      return fullText.contains(searchTerm) || lineText.contains(searchTerm);
    });
    if (idx >= 0) {
      setState(() {
        _currIndex = idx;
        if (forceShowList) _showInitialMessage = false;
      });
      _scrollToIndex();
    } else if (lines.isNotEmpty) {
      setState(() {
        _currIndex = 0;
        if (forceShowList) _showInitialMessage = false;
      });
      _scrollToIndex();
    } else {
      setState(() => _showInitialMessage = true);
    }
  }

  void _scrollToIndex() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.scrollController.hasClients) {
        widget.scrollController.jumpTo(_currIndex * _getTickerBarHeight());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final double barWidth = TopBar.barWidthFor(widget.maxWidth);
    final double barH = _getTickerBarHeight();
    final double fontSize = _getTickerFontSize();

    final children = <Widget>[];
    if (widget.showDailyScheduleBox) {
      children.add(
        SizedBox(
          width: barWidth,
          child: DimWhenPlaying.builder(
            dim: widget.playing,
            builder: (context, dimmed) => DailyScheduleBox(
              dimmed: dimmed,
              schedule24h: widget.dailySchedule,
              currentTime: widget.currentTime,
              theme: widget.theme,
              onClose: widget.onCloseDailyScheduleBox ?? () {},
              onOpenEditor: widget.onOpenDailyScheduleEditor,
              width: barWidth,
            ),
          ),
        ),
      );
      children.add(const SizedBox(height: TopBar.dailyGap));
    }
    if (widget.showDeepThink) {
      children.add(
        SizedBox(
          width: barWidth,
          height: TopBar.deepThinkHeight,
          child: Center(
            child: DeepThinkText(
              DeepThinkText.tripText,
              style: TextStyle(
                fontSize: TopBar.deepThinkFontSize,
                fontWeight: FontWeight.w700,
                color: widget.theme.textColor.withValues(alpha: 0.8),
                letterSpacing: 1.0,
              ),
            ),
          ),
        ),
      );
      children.add(const SizedBox(height: TopBar.deepThinkGap));
    }
    if (widget.showGoalBars) {
      children.add(
        SizedBox(
          width: barWidth,
          height: barH,
          child: GoalTitleDisplay(
            title: widget.sidebarTitle,
            active: !_showInitialMessage,
            fontSize: fontSize,
            theme: widget.theme,
            width: barWidth,
          ),
        ),
      );
      children.add(const SizedBox(height: TopBar.goalTickerGap));
      children.add(
        SizedBox(
          width: barWidth,
          height: barH,
          child: TopBarTicker(
            lines: _flattenedLines,
            currIndex: _currIndex,
            scrollController: widget.scrollController,
            rowHeight: barH,
            columnWidth: barWidth,
            fontSize: fontSize,
            theme: widget.theme,
            showInitialMessage: _showInitialMessage,
            onResetIndex: () {
              setState(() => _showInitialMessage = true);
              widget.onClose();
            },
            onUpdateIndex: (newIdx) {
              setState(() => _currIndex = newIdx);
              _scrollToIndex();
            },
            maxWidth: null,
          ),
        ),
      );
    }

    return SizedBox(
      width: widget.maxWidth,
      height: widget.preferredSize.height,
      child: Padding(
        padding: const EdgeInsets.only(top: TopBar.topGap),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}
