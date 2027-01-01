import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'widgets/slide_panel.dart';
import 'widgets/top_bar.dart';
import 'widgets/info_bar.dart';
import 'widgets/set_group.dart';
import 'widgets/goal_list_sidebar.dart';
import 'widgets/awareness_list_sidebar.dart';
import 'widgets/settings_dialog.dart';
import 'widgets/full_screen_button.dart';
import 'widgets/version_label_button.dart';
import 'services/version_notes.dart';
import 'services/external_app.dart';
import 'widgets/background_engine.dart';
import 'widgets/daily_schedule_dialog.dart';
import 'widgets/focus_mode/focus_mode_screen.dart';
import 'widgets/focus_mode/focus_mode_steps.dart';

import 'models/display_mode.dart';
import 'models/clock_marker.dart';
import 'widgets/modes/normal_mode_view.dart';
import 'widgets/modes/info_bar_mode_view.dart';
import 'widgets/modes/timeline_mode_view.dart';
import 'widgets/modes/slim_mode_view.dart';
import 'widgets/modes/trip_mode_view.dart';
import 'widgets/control_column.dart';
import 'widgets/dim_when_playing.dart';
import 'widgets/scaled_area.dart';
import 'services/trip_background_settings.dart';
import 'services/monitor_tracker.dart';

import 'services/meta_service.dart';
import 'services/audio_manager.dart';
import 'services/daily_schedule_service.dart';
import 'services/focus_mode_settings.dart';
import 'services/focus_text_settings.dart';
import 'package:video_player/video_player.dart';
import 'models/design_theme.dart';
import 'app_version.dart';
import 'services/window_fit.dart';
import 'services/list_period.dart';
import 'package:screen_retriever/screen_retriever.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    await windowManager.ensureInitialized();
    // 창이 모니터보다 크면 제목줄이 화면 밖으로 나가 마우스로 옮길 수 없다 → 작업 영역에 맞춘다.
    final Rect bounds = await _initialWindowBounds();
    WindowOptions windowOptions = WindowOptions(
      size: bounds.size,
      center: false,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
      minimumSize: fitMinimumSize(kMinWindowSize, bounds.size),
      title: 'Flow $appVersionLabel',
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setBounds(bounds);
      await windowManager.setHasShadow(false);
      await windowManager.show();
      await windowManager.focus();
    });
  }
  runApp(const MyApp());
}

/// 처음 창 위치·크기 (논리 픽셀). 크기는 가장 작은 모니터 작업 영역(작업표시줄 제외)에 맞추고,
/// 위치는 주 모니터 가운데. 어느 모니터로 옮겨도 화면보다 크지 않다.
Future<Rect> _initialWindowBounds() async {
  try {
    final display = await screenRetriever.getPrimaryDisplay();
    final all = await screenRetriever.getAllDisplays();
    final Offset pos = display.visiblePosition ?? Offset.zero;
    final Size size = display.visibleSize ?? display.size;
    final Size desired = fitToSmallestScreen(
      kDesiredWindowSize,
      all.map((d) => d.visibleSize ?? d.size),
    );
    return fitWindowToScreen(desired: desired, workArea: pos & size);
  } catch (_) {
    // 모니터 정보를 못 읽으면 작은 화면(1280x680)에도 들어가는 크기로 띄운다.
    return fitWindowToScreen(
      desired: kDesiredWindowSize,
      workArea: const Rect.fromLTWH(0, 0, 1280, 680),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      color: Colors.transparent,
      theme: ThemeData(
        brightness: Brightness.dark,
        canvasColor: Colors.transparent,
        scaffoldBackgroundColor: Colors.transparent,
        cardColor: Colors.transparent,
        dialogTheme: const DialogThemeData(backgroundColor: Colors.transparent),
      ),
      home: const MainArea(),
    );
  }
}

class MainArea extends StatefulWidget {
  const MainArea({super.key});

  /// 앱을 켤 때 타이머 기본 시간 (v1.20.1 사용자 지시 "설정의 타이머 시간 설정 기본 3:0:0") — 설정에서 바꾼 값은 그 실행 동안만.
  static const int defaultTimerSeconds = 3 * 3600;
  @override
  State<MainArea> createState() => _MainAreaState();
}

class _MainAreaState extends State<MainArea> with WindowListener {
  final ValueNotifier<int> _currentSecondsNotifier = ValueNotifier<int>(MainArea.defaultTimerSeconds);
  final ValueNotifier<int> _counterNotifier = ValueNotifier<int>(0);
  final ValueNotifier<double> _metaPointNotifier = ValueNotifier<double>(60.0);
  final ValueNotifier<double> _focusPercentageNotifier = ValueNotifier<double>(
    0.0,
  );
  final ValueNotifier<bool> _isRunningNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _showMessageNotifier = ValueNotifier<bool>(false);

  int _maxSeconds = MainArea.defaultTimerSeconds;
  Timer? _timer;
  Timer? _clockTimer;
  String _glowMessage = "내가 1조부자가 않이라니, 이상하다.";
  bool _isAlarmOn = true;
  final AudioManager _audioManager = AudioManager();

  bool _showSidebar = false;
  bool _showAwarenessSidebar = false;
  // 두 사이드바가 겹칠 때 마지막으로 조작한 패널을 위에 그린다.
  bool _awarenessSidebarOnTop = false;
  String _selectedSubGoal = "";
  // 2026-11-26: 메인 목표 칸에 보낸 항목이 알아차림 리스트에서 왔는지 (아니면 끝장 리스트)
  bool _mainFromAwareness = false;
  bool _showOverlay = false;
  String _overlayText = "";
  String _sidebarTitle = "";
  String? _sidebarFilePath;
  List<GoalItem> _sidebarGoals = [GoalItem()];
  final Map<String, int> _sidebarRunRecords = {}; // 끝장 리스트 실행 카운터 기록
  final Map<String, int> _awarenessRunRecords =
      {}; // 알아차림 리스트 실행 카운터 기록 (끝장 리스트와 별개)
  // 기간 박스(시작·끝 날짜): 사이드바를 닫아도 유지, 두 리스트 따로
  final ListPeriod _sidebarPeriod = ListPeriod();
  final ListPeriod _awarenessPeriod = ListPeriod();
  String _awarenessTitle = "";
  String? _awarenessFilePath;
  // 불러오기 폴더는 리스트별로 따로 기억한다 (서로 공유하지 않음)
  String? _goalLoadDirectory;
  String? _awarenessLoadDirectory;
  List<AwarenessItem> _awarenessItems = [AwarenessItem()];

  // Daily Schedule 상태
  bool _showDailyScheduleBox = false;
  List<String> _dailySchedule = List.filled(27, "");
  DateTime _currentTime = DateTime.now();

  String _bgVideoPath = "";
  // 2026-12-07 Trip 모드 창문 안 영상 (설정 '여행배경', 껐다 켜도 기억)
  // v1.17.0: 폴더(안의 영상 전부) 또는 고른 파일들을 연속 재생. _tripPlaylist = 지금 재생할 경로 목록
  TripBackground _tripBackground = TripBackground.none;
  List<String> _tripPlaylist = const [];
  // 2026-12-07 멀티 모니터: 다른 모니터로 옮기면 영상이 멈추므로 재생기를 새로 만든다.
  // 값이 바뀌면 TripWindow도 영상을 다시 연다.
  int _videoReloadToken = 0;

  /// 리셋 버튼을 누를 때마다 1 오른다 → Trip 영상을 처음 위치로 (v1.14.10).
  int _videoRestartToken = 0;
  int _tripUrlRestartToken = 0; // 설정 '배경' 버튼(URL 모드) → 첫 URL부터 다시 (v1.21.0)
  late final MonitorTracker _monitorTracker = MonitorTracker(
    onMonitorChanged: _reloadVideosAfterMonitorChange,
  );
  double _playbackSpeed = 1.0;
  double _bgOpacity = 1.0;
  double _uiOpacity = 1.0;
  VideoPlayerController? _videoPlayerController;
  bool _isMaximized = false;
  // 2026-12-06 집중모드: 설정 켜짐 여부 / 지금 전체화면 안내 중인지 / 시작 전 전체화면이었는지
  bool _focusModeOn = false;
  bool _focusModeActive = false;
  // 2026-12-07: 시작할 때마다 문서/FlowSettings/초집중문장.txt에서 새로 읽는다
  List<String> _focusSteps = focusModeSteps;
  bool _wasFullScreenBeforeFocus = false;
  // v1.17.1 전체 화면 버튼(오른쪽 아래)·F11·Esc. 집중모드가 켜고 끈 것도 여기에 맞춘다.
  bool _isFullScreen = false;

  /// 버전 표시와 전체 화면 버튼 사이 간격 (v1.17.2)
  static const double versionLabelGap = 8;

  LogicalKeyboardKey? _targetKey;
  final FocusNode _focusNode = FocusNode();
  final ScrollController _subGoalScrollController = ScrollController();
  Timer? _messageTimer;
  DisplayMode _currentMode = DisplayMode.values.first; // 앱 시작 = 1번 모드(trip)
  List<ClockMarker> _clickMarkers = [];
  int _sessionStartTimeInSeconds = 0;
  AppThemeMode _currentThemeMode = AppThemeMode.dark;
  AppThemeData get _currentTheme => AppThemeData.getTheme(_currentThemeMode);

  @override
  void initState() {
    super.initState();
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      windowManager.addListener(this);
      _monitorTracker.start();
    }
    _audioManager.init(_isAlarmOn);
    _currentSecondsNotifier.value = _maxSeconds;
    // v1.14.10 사용자 지시: 영상은 타이머를 따른다(▶ 재생, ⏸·시간 끝 멈춤)
    _isRunningNotifier.addListener(_syncBgVideoPlaying);
    _startTimer();
    _startClockTimer();
    _updateBackground();
    _loadInitialMetaPoint();
    _loadDailySchedule();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
    FocusModeSettings.load().then((on) {
      if (mounted) setState(() => _focusModeOn = on);
    });
    TripBackgroundSettings.load().then((trip) {
      if (mounted) {
        setState(() {
          _tripBackground = trip;
          _tripPlaylist = trip.playlist();
        });
      }
    });
  }

  bool get _isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  /// 끝장 리스트 🎯로 보내면 창을 전체화면으로 하고 집중모드 안내를 띄운다.
  Future<void> _startFocusMode() async {
    if (_focusModeActive) return;
    final steps = await FocusTextSettings.loadSteps();
    if (!mounted || _focusModeActive) return;
    setState(() {
      _focusSteps = steps;
      _focusModeActive = true;
    });
    if (_isDesktop) {
      _wasFullScreenBeforeFocus = await windowManager.isFullScreen();
      if (!_wasFullScreenBeforeFocus) await windowManager.setFullScreen(true);
      if (mounted) setState(() => _isFullScreen = true);
    }
  }

  /// 마지막 글 다음 누름·Esc: 안내를 닫고 원래 창 크기·메인 화면으로 돌아간다.
  Future<void> _endFocusMode() async {
    if (!_focusModeActive) return;
    setState(() => _focusModeActive = false);
    _focusNode.requestFocus();
    if (_isDesktop && !_wasFullScreenBeforeFocus) {
      await windowManager.setFullScreen(false);
      if (mounted) setState(() => _isFullScreen = false);
    }
  }

  @override
  void dispose() {
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      windowManager.removeListener(this);
      _monitorTracker.dispose();
    }
    _timer?.cancel();
    _clockTimer?.cancel();
    _audioManager.dispose();
    _focusNode.dispose();
    _subGoalScrollController.dispose();
    _messageTimer?.cancel();
    _currentSecondsNotifier.dispose();
    _counterNotifier.dispose();
    _metaPointNotifier.dispose();
    _focusPercentageNotifier.dispose();
    _isRunningNotifier.dispose();
    _showMessageNotifier.dispose();
    super.dispose();
  }

  void _startClockTimer() {
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
  }

  void _loadDailySchedule() async {
    final list = await DailyScheduleService.loadSchedule();
    if (mounted) {
      setState(() {
        _dailySchedule = list;
      });
    }
  }

  void _openDailyScheduleDialog() async {
    final list = await DailyScheduleService.loadSchedule();
    if (!mounted) return;
    setState(() {
      _dailySchedule = list;
      _showDailyScheduleBox = true; // Daily 아이콘 누르면 상단 스케줄 박스도 자동 표시
    });
    showDialog(
      context: context,
      builder: (context) => DailyScheduleDialog(
        initialSchedule: _dailySchedule,
        theme: _currentTheme,
        onSave: (updatedList) {
          setState(() {
            _dailySchedule = updatedList;
            _showDailyScheduleBox = true;
          });
        },
      ),
    ).then((_) => _focusNode.requestFocus());
  }

  void _enforceTransparency() {
    if (kIsWeb || !(Platform.isWindows || Platform.isLinux || Platform.isMacOS))
      return;
    for (int delay in [100, 300, 800]) {
      Future.delayed(Duration(milliseconds: delay), () async {
        if (!mounted) return;
        await windowManager.setBackgroundColor(Colors.transparent);
        await windowManager.setHasShadow(false);
        setState(() {});
      });
    }
  }

  @override
  void onWindowMaximize() {
    setState(() => _isMaximized = true);
    _enforceTransparency();
  }

  @override
  void onWindowUnmaximize() {
    setState(() => _isMaximized = false);
    _enforceTransparency();
  }

  @override
  void onWindowMove() => _monitorTracker.windowMoved();

  @override
  void onWindowMoved() => _monitorTracker.windowMoved();

  void _reloadVideosAfterMonitorChange() {
    if (!mounted) return;
    setState(() => _videoReloadToken++);
    _updateBackground(resume: true);
  }

  @override
  void onWindowResized() {
    _enforceTransparency();
  }

  @override
  void onWindowRestore() {
    setState(() => _isMaximized = false);
    _enforceTransparency();
  }

  void _loadInitialMetaPoint() async {
    final history = await MetaService.loadTodayHistory();
    if (mounted)
      _metaPointNotifier.value = MetaService.calculateCurrentPoint(history);
  }

  /// [resume]이면 보던 위치부터 이어서 재생한다(모니터 이동 뒤 다시 만들 때).
  void _updateBackground({bool resume = false}) async {
    final Duration? resumeAt = resume
        ? _videoPlayerController?.value.position
        : null;
    if (_videoPlayerController != null) {
      await _videoPlayerController!.dispose();
      _videoPlayerController = null;
    }
    if (_bgVideoPath.isNotEmpty) {
      File file = File(_bgVideoPath);
      if (await file.exists() && _isVideoFile(_bgVideoPath)) {
        final vController = VideoPlayerController.file(file);
        try {
          await vController.initialize();
          await vController.setLooping(true);
          await vController.setVolume(_isAlarmOn ? 1.0 : 0.0);
          await vController.setPlaybackSpeed(_playbackSpeed);
          if (resumeAt != null) await vController.seekTo(resumeAt);
          if (mounted) {
            setState(() {
              _videoPlayerController = vController;
            });
            if (_isRunningNotifier.value) await vController.play();
          }
        } catch (e) {
          debugPrint("로드 에러: $e");
        }
      }
    }
  }

  bool _isVideoFile(String path) => [
    '.mp4',
    '.mov',
    '.avi',
    '.wmv',
    '.mkv',
  ].any((ext) => path.toLowerCase().endsWith(ext));

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (_isRunningNotifier.value && _currentSecondsNotifier.value > 0) {
        _currentSecondsNotifier.value--;
        if (_currentSecondsNotifier.value == 300)
          _audioManager.playAlarm("1test.mp3");
      } else if (_isRunningNotifier.value) {
        _isRunningNotifier.value = false;
        _audioManager.playAlarm("1test.mp3");
        _finalizeAndSync();
      }
    });
  }

  String _formatDuration(int totalSeconds) {
    int h = totalSeconds ~/ 3600;
    int m = (totalSeconds % 3600) ~/ 60;
    int s = totalSeconds % 60;
    return "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  Future<void> _finalizeAndSync() async {
    await MetaService.finalizeSession(
      _counterNotifier.value,
      _metaPointNotifier.value,
    );
    final results = await MetaService.recalculateToday();
    if (mounted) {
      _metaPointNotifier.value = results['meta'] ?? 60.0;
      _focusPercentageNotifier.value =
          ((results['focusIncrease'] ?? 0.0) / _maxSeconds * 100).clamp(
            0.0,
            100.0,
          );
    }
  }

  void _incrementCounter() {
    if (!_isRunningNotifier.value) return;
    final newMarker = ClockMarker(
      count: _counterNotifier.value + 1,
      position: (_maxSeconds - _currentSecondsNotifier.value) / _maxSeconds,
      timeSeconds: _currentSecondsNotifier.value,
    );
    setState(() => _clickMarkers = [..._clickMarkers, newMarker]);
    if (_counterNotifier.value < 999) _counterNotifier.value++;
    MetaService.saveDailyLog(_counterNotifier.value, "XP", 0).then((_) async {
      final h = await MetaService.loadTodayHistory();
      if (mounted)
        _metaPointNotifier.value = MetaService.calculateCurrentPoint(h);
    });
    if (_glowMessage.isNotEmpty) {
      _showMessageNotifier.value = true;
      _messageTimer?.cancel();
      _messageTimer = Timer(
        const Duration(seconds: 2),
        () => _showMessageNotifier.value = false,
      );
    }
  }

  void _showTimeEditDialog() {
    bool wasRunning = _isRunningNotifier.value;
    _isRunningNotifier.value = false;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SettingsDialog(
        initialMaxSeconds: _maxSeconds,
        initialGlowMessage: _glowMessage,
        initialIsAlarmOn: _isAlarmOn,
        initialBgVideoPath: _bgVideoPath,
        initialPlaybackSpeed: _playbackSpeed,
        initialBgOpacity: _bgOpacity,
        initialUiOpacity: _uiOpacity,
        initialTargetKey: _targetKey,
        initialFocusModeOn: _focusModeOn,
        initialTrip: _tripBackground,
        onRestartTrip: () => setState(() => _tripUrlRestartToken++),
        onApply:
            ({
              newSeconds,
              newMessage,
              newAlarm,
              newPath,
              newSpeed,
              newBgOpacity,
              newUiOpacity,
              newKey,
              newFocusMode,
              newTrip,
            }) {
              setState(() {
                if (newSeconds != null) {
                  _maxSeconds = newSeconds;
                  _currentSecondsNotifier.value = _maxSeconds;
                }
                if (newMessage != null) _glowMessage = newMessage;
                if (newAlarm != null) {
                  _isAlarmOn = newAlarm;
                  _audioManager.toggleSound(_isAlarmOn);
                }
                if (newPath != null) {
                  _bgVideoPath = newPath;
                  _updateBackground();
                }
                if (newSpeed != null) {
                  _playbackSpeed = newSpeed;
                  if (_videoPlayerController != null)
                    _videoPlayerController!.setPlaybackSpeed(newSpeed);
                }
                if (newBgOpacity != null) _bgOpacity = newBgOpacity;
                if (newUiOpacity != null) _uiOpacity = newUiOpacity;
                if (newKey != null) _targetKey = newKey;
                if (newFocusMode != null) {
                  _focusModeOn = newFocusMode;
                  FocusModeSettings.save(newFocusMode);
                }
                if (newTrip != null) {
                  _tripBackground = newTrip;
                  _tripPlaylist = newTrip.playlist();
                  TripBackgroundSettings.save(newTrip);
                }
                _isRunningNotifier.value = wasRunning;
              });
            },
      ),
    ).then((_) => _focusNode.requestFocus());
  }

  void _openVirtualNotepad() async {
    if (kIsWeb || !Platform.isWindows) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("모바일에서는 시스템 메모장 실행이 제한됩니다.")),
      );
      return;
    }
    try {
      await ExternalApp.open('notepad.exe');
    } catch (e) {
      debugPrint("실행 에러: $e");
    }
  }

  void _toggleVideoSound() {
    setState(() {
      _isAlarmOn = !_isAlarmOn;
      _audioManager.toggleSound(_isAlarmOn);
      if (_videoPlayerController != null)
        _videoPlayerController!.setVolume(_isAlarmOn ? 1.0 : 0.0);
    });
  }

  /// PC 배경 영상을 타이머 상태에 맞춘다 (재생 중이면 재생, 아니면 그 자리에서 멈춤).
  void _syncBgVideoPlaying() {
    final c = _videoPlayerController;
    if (c == null || !c.value.isInitialized) return;
    _isRunningNotifier.value ? c.play() : c.pause();
  }

  void _resetTimer() {
    _currentSecondsNotifier.value = _maxSeconds;
    _isRunningNotifier.value = false;
    // v1.14.10 사용자 지시: 리셋하면 영상도 처음 위치로 (PC 배경 + Trip 창문)
    _videoPlayerController?.seekTo(Duration.zero);
    setState(() {
      _clickMarkers = [];
      _videoRestartToken++;
    });
    _finalizeAndSync();
  }

  void _resetCounter() {
    _counterNotifier.value = 0;
    setState(() => _clickMarkers = []);
    _finalizeAndSync();
  }

  void _toggleDisplayMode() {
    setState(() {
      _currentMode = DisplayMode
          .values[(_currentMode.index + 1) % DisplayMode.values.length];
      if (_currentMode == DisplayMode.slim)
        _sessionStartTimeInSeconds = _currentSecondsNotifier.value;
    });
  }

  /// 모바일 영역 비율 (가로/세로). v1.16.1 사용자 선택 "세로 9:16".
  static const double _mobileAspect = 9 / 16;

  /// 화면 가운데 모바일 영역 폭 = 높이 × 9/16, 창이 더 좁으면 창 폭.
  // 왼쪽 컨트롤 아이콘 줄 왼쪽 위치: 줄 가운데 = 화면의 Daily 박스 왼쪽 끝 (v1.17.0)
  double _controlColumnLeft(BoxConstraints constraints, Size screenSize) {
    final double colW = ControlColumn.outerWidthFor(
      ControlColumn.iconSizeFor(screenSize),
    );
    final double dailyLeft = TopBar.dailyLeftFor(
      _mobileAreaWidth(constraints),
      colW,
    );
    return (dailyLeft - colW / 2).clamp(0.0, double.infinity);
  }

  /// 전체 화면 켜기/끄기 (v1.17.1). [on]이 없으면 바꾼다.
  Future<void> _setFullScreen([bool? on]) async {
    if (!_isDesktop) return;
    final bool next = on ?? !await windowManager.isFullScreen();
    await windowManager.setFullScreen(next);
    if (mounted) setState(() => _isFullScreen = next);
  }

  /// 왼쪽 접기 버튼·오른쪽 전체 화면 버튼 가운데 높이(아래에서) = 하단 버튼 줄 가운데 (v1.16.5).
  double _bottomButtonCenter(BoxConstraints constraints) =>
      constraints.maxHeight * 0.02 +
      SetGroup.heightFor(
            constraints.maxWidth,
            constraints.maxHeight,
            _currentMode == DisplayMode.trip ? SetGroup.tripPlayScale : 1.0,
          ) /
          2;

  // 전체 화면 버튼 왼쪽 위치: 버튼 가운데 = 화면의 Daily 박스 오른쪽 끝 (v1.17.1 사용자 지시
  // "Daily 박스 오른쪽 끝에 수직으로 맞추어 정렬, 화면 오른쪽 아래") — 왼쪽 아이콘 줄과 좌우 대칭.
  double _fullScreenButtonLeft(BoxConstraints constraints, Size screenSize) {
    final double s = ControlColumn.iconSizeFor(screenSize);
    final double areaW = _mobileAreaWidth(constraints);
    final double right = TopBar.dailyRightFor(
      areaW,
      ControlColumn.outerWidthFor(s),
    );
    return (right - s / 2).clamp(0.0, areaW - s);
  }

  // 버전 표시 최대 폭 = 하단 버튼 줄(가운데) 오른쪽 끝 ~ 전체 화면 버튼 사이 (양쪽 간격 versionLabelGap)
  double _versionLabelMaxWidth(BoxConstraints constraints, Size screenSize) {
    final double groupRight =
        _mobileAreaWidth(constraints) / 2 +
        SetGroup.visibleWidthFor(
              constraints.maxWidth,
              constraints.maxHeight,
              _currentMode == DisplayMode.trip ? SetGroup.tripPlayScale : 1.0,
            ) /
            2;
    final double space =
        _fullScreenButtonLeft(constraints, screenSize) -
        groupRight -
        versionLabelGap * 2;
    return space.clamp(0.0, double.infinity);
  }

  double _mobileAreaWidth(BoxConstraints c) {
    final w = c.maxHeight * _mobileAspect;
    return w < c.maxWidth ? w : c.maxWidth;
  }

  void _toggleTheme() {
    setState(
      () => _currentThemeMode = AppThemeMode
          .values[(_currentThemeMode.index + 1) % AppThemeMode.values.length],
    );
  }

  @override
  Widget build(BuildContext context) {
    final double aspectRatio =
        MediaQuery.of(context).size.width / MediaQuery.of(context).size.height;
    final Size screenSize = MediaQuery.of(context).size;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        // v1.17.1: F11 = 전체 화면 켜기/끄기, Esc = 전체 화면 끝내기 (집중모드 중에는 집중모드가 Esc를 쓴다)
        if (event is KeyDownEvent && !_focusModeActive) {
          if (event.logicalKey == LogicalKeyboardKey.f11) {
            _setFullScreen();
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.escape && _isFullScreen) {
            _setFullScreen(false);
            return KeyEventResult.handled;
          }
        }
        if (event is KeyDownEvent && event.logicalKey == _targetKey) {
          _incrementCounter();
          setState(() {
            _overlayText = _glowMessage.isNotEmpty
                ? _glowMessage
                : _targetKey!.keyLabel.toUpperCase();
            _showOverlay = true;
          });
          Future.delayed(
            const Duration(milliseconds: 800),
            () => setState(() => _showOverlay = false),
          );
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                BackgroundEngine(
                  key: ValueKey("bg_${_isMaximized}_$_bgVideoPath"),
                  bgVideoPath: _bgVideoPath,
                  bgOpacity: _bgOpacity,
                  videoPlayerController: _videoPlayerController,
                  // 2026-12-07 사용자 지시: 모든 모드 앱 배경 = 완전 검정 (v1.14.4)
                  backgroundColor: BackgroundEngine.appBackgroundColor,
                ),
                SafeArea(
                  // 2026-12-07 사용자 지시(모든 모드): 컨트롤 아이콘 = 왼쪽 세로 줄, 화면 맨 위 첫 번째.
                  // 나머지(Daily·목표·STEP·본문·하단 버튼)는 그 오른쪽에 쌓아 겹치지 않는다.
                  // v1.16.1 사용자 지시: 화면 가운데 세로 9:16 모바일 영역 안에 배치한다.
                  // 아이콘 줄은 영역 왼쪽(좌측 끝으로 보내지 않음), Daily·목표는 그 바로 옆,
                  // 본문(액자)·하단 버튼은 좌우 같은 여백 → 가운데가 화면 정중앙.
                  child: Center(
                    child: SizedBox(
                      width: _mobileAreaWidth(constraints),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: LayoutBuilder(
                              builder: (context, area) {
                                final double colW = ControlColumn.outerWidthFor(
                                  ControlColumn.iconSizeFor(screenSize),
                                );
                                final double barMaxWidth =
                                    (area.maxWidth - colW) /
                                    TopBar.displayScale;
                                // Trip 모드: 목표·FINISH 2줄 없음 → 비운 높이만큼 창문 액자가 커진다
                                final bool showGoalBars =
                                    _currentMode != DisplayMode.trip;
                                return Column(
                                  children: [
                                    // 상부 표시부 2/3 축소 (2026-12-07). 높이는 보이는 것만큼(Daily 유무, Trip 여부)
                                    Padding(
                                      padding: EdgeInsets.only(left: colW),
                                      child: ScaledArea(
                                        scale: TopBar.displayScale,
                                        unscaledHeight: TopBar.heightFor(
                                          barMaxWidth,
                                          screenSize.height,
                                          showDailyScheduleBox:
                                              _showDailyScheduleBox,
                                          showGoalBars: showGoalBars,
                                          showDeepThink: !showGoalBars,
                                        ),
                                        // v1.16.9: 재생 중 Daily 박스 어둡게 → 재생 상태만 따로 듣는다
                                        child: ValueListenableBuilder<bool>(
                                          valueListenable: _isRunningNotifier,
                                          builder: (context, isRunning, _) =>
                                              TopBar(
                                                playing: isRunning,
                                                selectedSubGoal:
                                                    _selectedSubGoal,
                                                sidebarGoals: _mainFromAwareness
                                                    ? _awarenessItems
                                                    : _sidebarGoals,
                                                scrollController:
                                                    _subGoalScrollController,
                                                maxWidth: barMaxWidth,
                                                maxHeight: screenSize.height,
                                                onClose: () => setState(
                                                  () => _selectedSubGoal = "",
                                                ),
                                                theme: _currentTheme,
                                                sidebarTitle: _sidebarTitle,
                                                showGoalBars: showGoalBars,
                                                // v1.20.0: Trip 모드 Daily 박스 아래 '2027 Deep Think 3Hour'
                                                showDeepThink: !showGoalBars,
                                                showDailyScheduleBox:
                                                    _showDailyScheduleBox,
                                                dailySchedule: _dailySchedule,
                                                currentTime: _currentTime,
                                                onCloseDailyScheduleBox: () =>
                                                    setState(
                                                      () =>
                                                          _showDailyScheduleBox =
                                                              false,
                                                    ),
                                                onOpenDailyScheduleEditor:
                                                    _openDailyScheduleDialog,
                                              ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: colW,
                                        ),
                                        child: AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 500,
                                          ),
                                          child: _buildModeContent(constraints),
                                        ),
                                      ),
                                    ),
                                    ValueListenableBuilder<int>(
                                      valueListenable: _currentSecondsNotifier,
                                      builder: (context, seconds, _) =>
                                          ValueListenableBuilder<bool>(
                                            valueListenable: _isRunningNotifier,
                                            builder: (context, isRunning, _) {
                                              if (_currentMode ==
                                                      DisplayMode.slim &&
                                                  (_sessionStartTimeInSeconds -
                                                          seconds >=
                                                      60) &&
                                                  isRunning) {
                                                return const SizedBox.shrink();
                                              }
                                              // v1.16.6: 재생 중엔 하단 버튼을 어둡게 (마우스 올리면 밝게)
                                              // v1.16.8: 재생 버튼 안 물은 어둡게 하지 않는다 → 밝기를 SetGroup에 넘김
                                              return DimWhenPlaying.builder(
                                                dim: isRunning,
                                                builder: (context, dimmed) =>
                                                    SetGroup(
                                                      controlOpacity: dimmed
                                                          ? DimWhenPlaying
                                                                .dimOpacity
                                                          : 1.0,
                                                      isRunning: isRunning,
                                                      onToggle: () {
                                                        if (seconds <= 0) {
                                                          _currentSecondsNotifier
                                                                  .value =
                                                              _maxSeconds;
                                                          setState(
                                                            () =>
                                                                _clickMarkers =
                                                                    [],
                                                          );
                                                        }
                                                        _isRunningNotifier
                                                                .value =
                                                            !_isRunningNotifier
                                                                .value;
                                                        if (!_isRunningNotifier
                                                            .value)
                                                          _finalizeAndSync();
                                                      },
                                                      onReset: _resetTimer,
                                                      isAlarmOn: _isAlarmOn,
                                                      onToggleSound:
                                                          _toggleVideoSound,
                                                      theme: _currentTheme,
                                                      screenMaxHeight:
                                                          constraints.maxHeight,
                                                      screenMaxWidth:
                                                          constraints.maxWidth,
                                                      progress: _maxSeconds > 0
                                                          ? ((_maxSeconds -
                                                                        seconds) /
                                                                    _maxSeconds)
                                                                .clamp(0.0, 1.0)
                                                          : 0.0,
                                                      playScale:
                                                          _currentMode ==
                                                              DisplayMode.trip
                                                          ? SetGroup
                                                                .tripPlayScale
                                                          : 1.0,
                                                    ),
                                              );
                                            },
                                          ),
                                    ),
                                    SizedBox(
                                      height: constraints.maxHeight * 0.02,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          // v1.17.0 사용자 지시 "좌측 열기닫기 아이콘 수직 중앙은 스케줄 끝단과 일치"
                          // (선택: 버튼 세로선 = Daily 박스 왼쪽 끝). 높이는 그대로 아래.
                          Positioned(
                            top: 0,
                            left: _controlColumnLeft(constraints, screenSize),
                            bottom: 0,
                            child: ValueListenableBuilder<bool>(
                              valueListenable: _isRunningNotifier,
                              builder: (context, isRunning, _) => ControlColumn(
                                // v1.16.6: 재생이 시작되면 아이콘 줄을 접고 접기 버튼을 어둡게
                                playing: isRunning,
                                iconSize: ControlColumn.iconSizeFor(screenSize),
                                // v1.16.5: 접기 버튼 가운데 = 하단 버튼 줄(SetGroup) 가운데 높이.
                                // 줄 아래 여백(높이 2%) + 줄 높이의 절반.
                                toggleCenterFromBottom: _bottomButtonCenter(
                                  constraints,
                                ),
                                onDailyPressed: _openDailyScheduleDialog,
                                onMemoPressed: _openVirtualNotepad,
                                onToggleSiderbar: () => setState(() {
                                  _showSidebar = !_showSidebar;
                                  if (_showSidebar) {
                                    _awarenessSidebarOnTop = false;
                                  }
                                }),
                                onToggleAwarenessSidebar: () => setState(() {
                                  _showAwarenessSidebar =
                                      !_showAwarenessSidebar;
                                  if (_showAwarenessSidebar) {
                                    _awarenessSidebarOnTop = true;
                                  }
                                }),
                                onSettingsPressed: _showTimeEditDialog,
                                onToggleTheme: _toggleTheme,
                                onToggleDisplayMode: _toggleDisplayMode,
                                currentModeName: _currentMode.name,
                                theme: _currentTheme,
                              ),
                            ),
                          ),
                          // v1.17.1 전체 화면 버튼 + v1.17.2 그 왼쪽 버전 표시(v번호_날짜, 누르면 버전관리.txt).
                          // 오른쪽 끝을 고정해 버튼 자리는 그대로, 글자는 버튼 세로 가운데에 맞춘다.
                          if (_isDesktop)
                            Positioned(
                              right:
                                  _mobileAreaWidth(constraints) -
                                  _fullScreenButtonLeft(
                                    constraints,
                                    screenSize,
                                  ) -
                                  ControlColumn.iconSizeFor(screenSize),
                              bottom:
                                  (_bottomButtonCenter(constraints) -
                                          ControlColumn.iconSizeFor(
                                                screenSize,
                                              ) /
                                              2)
                                      .clamp(0.0, double.infinity),
                              child: ValueListenableBuilder<bool>(
                                valueListenable: _isRunningNotifier,
                                builder: (context, isRunning, _) => Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    VersionLabelButton(
                                      playing: isRunning,
                                      fontSize: VersionLabelButton.fontSizeFor(
                                        ControlColumn.iconSizeFor(screenSize),
                                      ),
                                      onPressed: VersionNotes.open,
                                      maxWidth: _versionLabelMaxWidth(
                                        constraints,
                                        screenSize,
                                      ),
                                    ),
                                    const SizedBox(width: versionLabelGap),
                                    FullScreenButton(
                                      fullScreen: _isFullScreen,
                                      playing: isRunning,
                                      size: ControlColumn.iconSizeFor(
                                        screenSize,
                                      ),
                                      theme: _currentTheme,
                                      onPressed: _setFullScreen,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                // 겹칠 때 마지막으로 조작한 패널이 위에 보이도록 나중에 그린다.
                // v1.18.4: 두 리스트는 늘 자리를 두고 SlidePanel이 열고 닫을 때 서서히 밀어 넣고 뺀다.
                if (_awarenessSidebarOnTop) ...[
                  _buildGoalSidebar(),
                  _buildAwarenessSidebar(),
                ] else ...[
                  _buildAwarenessSidebar(),
                  _buildGoalSidebar(),
                ],
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 4000),
                      opacity: _showOverlay ? 1.0 : 0.0,
                      child: Container(
                        alignment: Alignment.center,
                        child: Text(
                          _overlayText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: aspectRatio * 80,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: [
                              const Shadow(blurRadius: 10, color: Colors.black),
                              Shadow(
                                blurRadius: 30,
                                color: Colors.blueAccent.withValues(alpha: 0.8),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_focusModeActive)
                  Positioned.fill(
                    child: FocusModeScreen(
                      onFinish: _endFocusMode,
                      steps: _focusSteps,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildGoalSidebar() {
    // 순서가 바뀌어도 패널 상태(입력 중인 내용)가 유지되도록 고정 key를 쓴다.
    return Positioned(
      key: const ValueKey('goalSidebar'),
      top: 0,
      right: 0,
      bottom: 0,
      child: SlidePanel(
        show: _showSidebar,
        fromRight: true,
        child: GoalListSidebar(
          onBringToFront: () {
            if (_awarenessSidebarOnTop) {
              setState(() => _awarenessSidebarOnTop = false);
            }
          },
          runRecords: _sidebarRunRecords,
          period: _sidebarPeriod,
          onRunRecordsChanged: () => setState(() {}),
          initialTitle: _sidebarTitle,
          initialGoals: _sidebarGoals,
          initialFilePath: _sidebarFilePath,
          onTitleChanged: (v) => setState(() => _sidebarTitle = v),
          onGoalsChanged: (v) => _sidebarGoals = v,
          onFilePathChanged: (v) => _sidebarFilePath = v,
          loadDirectory: _goalLoadDirectory,
          onLoadDirectoryChanged: (v) => _goalLoadDirectory = v,
          selectedGoal: _mainFromAwareness ? '' : _selectedSubGoal,
          onSelectGoal: (g) {
            _selectForMain(g, fromAwareness: false);
            // 집중모드가 켜져 있고 항목이 메인에 보내졌으면(같은 🎯로 끈 경우 제외) 시작
            if (_focusModeOn && g.isNotEmpty && _selectedSubGoal == g) {
              _startFocusMode();
            }
          },
          onDeleteGoal: (g) => _deleteFromMain(g, fromAwareness: false),
          onClose: () => setState(() => _showSidebar = false),
        ),
      ),
    );
  }

  Widget _buildAwarenessSidebar() {
    return Positioned(
      key: const ValueKey('awarenessSidebar'),
      top: 0,
      left: 0,
      bottom: 0,
      child: SlidePanel(
        show: _showAwarenessSidebar,
        fromRight: false,
        child: AwarenessListSidebar(
          onBringToFront: () {
            if (!_awarenessSidebarOnTop) {
              setState(() => _awarenessSidebarOnTop = true);
            }
          },
          runRecords: _awarenessRunRecords,
          period: _awarenessPeriod,
          onRunRecordsChanged: () => setState(() {}),
          initialTitle: _awarenessTitle,
          initialItems: _awarenessItems,
          initialFilePath: _awarenessFilePath,
          onTitleChanged: (v) => _awarenessTitle = v,
          onItemsChanged: (v) => _awarenessItems = v,
          onFilePathChanged: (v) => _awarenessFilePath = v,
          loadDirectory: _awarenessLoadDirectory,
          onLoadDirectoryChanged: (v) => _awarenessLoadDirectory = v,
          selectedItem: _mainFromAwareness ? _selectedSubGoal : '',
          onSelectItem: (g) => _selectForMain(g, fromAwareness: true),
          onDeleteItem: (g) => _deleteFromMain(g, fromAwareness: true),
          onClose: () => setState(() => _showAwarenessSidebar = false),
        ),
      ),
    );
  }

  /// 🎯로 항목을 메인 목표 칸에 보낸다. 같은 리스트의 같은 항목을 다시 누르면 끈다.
  /// 빈 값('')은 그 리스트가 새로만들기·불러오기를 한 것이라, 그 리스트에서 보낸 항목일 때만 지운다.
  void _selectForMain(String g, {required bool fromAwareness}) {
    final sameSource = _mainFromAwareness == fromAwareness;
    if (g.isEmpty) {
      if (sameSource && _selectedSubGoal.isNotEmpty) {
        setState(() => _selectedSubGoal = "");
      }
      return;
    }
    setState(() {
      if (sameSource && _selectedSubGoal == g) {
        _selectedSubGoal = "";
      } else {
        _selectedSubGoal = g;
        _mainFromAwareness = fromAwareness;
      }
    });
  }

  void _deleteFromMain(String g, {required bool fromAwareness}) {
    if (_mainFromAwareness == fromAwareness && _selectedSubGoal == g) {
      setState(() => _selectedSubGoal = "");
    }
  }

  Widget _buildModeContent(BoxConstraints constraints) {
    return ValueListenableBuilder<int>(
      valueListenable: _currentSecondsNotifier,
      builder: (context, seconds, _) => ValueListenableBuilder<bool>(
        valueListenable: _isRunningNotifier,
        builder: (context, isRunning, _) => ValueListenableBuilder<bool>(
          valueListenable: _showMessageNotifier,
          builder: (context, showMsg, _) {
            final viewProps = {
              'timeString': _formatDuration(seconds),
              'isRunning': isRunning,
              'progress': (seconds / _maxSeconds).clamp(0.0, 1.0),
              'glowMessage': _glowMessage,
              'showMessage': showMsg,
              'theme': _currentTheme,
            };
            if (_currentMode == DisplayMode.slim &&
                (_sessionStartTimeInSeconds - seconds >= 60) &&
                isRunning) {
              return ValueListenableBuilder<int>(
                valueListenable: _counterNotifier,
                builder: (context, counter, _) => SlimModeView(
                  counter: counter,
                  onIncrement: _incrementCounter,
                  onReset: _resetCounter,
                  theme: _currentTheme,
                  opacity: _uiOpacity,
                  isAlarmOn: _isAlarmOn,
                  onToggleSound: _toggleVideoSound,
                ),
              );
            }
            if (_currentMode == DisplayMode.trip) {
              return TripModeView(
                videoPaths: _tripPlaylist,
                urls: _tripBackground.useUrl ? _tripBackground.urls : const [],
                reloadToken: _videoReloadToken,
                playing: isRunning,
                restartToken: _videoRestartToken,
                urlRestartToken: _tripUrlRestartToken,
                onIncrement: _incrementCounter,
                opacity: _uiOpacity,
                // v1.18.4 사용자 지시: 집중모드 화면에서는 AD 버튼이 보이지도, 동작하지도 않게
                showDock: !_focusModeActive,
                frame: _tripBackground.frame,
                lens: _tripBackground.lens,
                pan: _tripBackground.pan,
                onPanChanged: (pan) {
                  setState(
                    () => _tripBackground = _tripBackground.copyWith(pan: pan),
                  );
                  TripBackgroundSettings.save(_tripBackground);
                },
              );
            }
            switch (_currentMode) {
              case DisplayMode.normal:
              case DisplayMode.slim:
              case DisplayMode.trip: // 위에서 TripModeView로 먼저 돌려준다
                return NormalModeView(
                  timeString: viewProps['timeString'] as String,
                  isRunning: viewProps['isRunning'] as bool,
                  progress: viewProps['progress'] as double,
                  glowMessage: viewProps['glowMessage'] as String,
                  showMessage: viewProps['showMessage'] as bool,
                  theme: viewProps['theme'] as AppThemeData,
                );
              case DisplayMode.infoBar:
                return InfoBarModeView(
                  infoBar: ValueListenableBuilder<int>(
                    valueListenable: _counterNotifier,
                    builder: (context, c, _) => InfoBar(
                      counter: c,
                      metaPoint: _metaPointNotifier.value,
                      focusPercentage: _focusPercentageNotifier.value,
                      onReset: _resetCounter,
                      theme: _currentTheme,
                    ),
                  ),
                  timeString: viewProps['timeString'] as String,
                  isRunning: viewProps['isRunning'] as bool,
                  progress: viewProps['progress'] as double,
                  glowMessage: viewProps['glowMessage'] as String,
                  showMessage: viewProps['showMessage'] as bool,
                  theme: viewProps['theme'] as AppThemeData,
                );
              case DisplayMode.timeline:
                return TimelineModeView(
                  totalSeconds: _maxSeconds,
                  currentSeconds: seconds,
                  markers: _clickMarkers,
                  timeString: viewProps['timeString'] as String,
                  isRunning: viewProps['isRunning'] as bool,
                  progress: viewProps['progress'] as double,
                  glowMessage: viewProps['glowMessage'] as String,
                  showMessage: viewProps['showMessage'] as bool,
                  onReset: _resetCounter,
                  theme: _currentTheme,
                );
            }
          },
        ),
      ),
    );
  }
}
