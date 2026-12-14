import 'dart:io';
import 'dart:math' show max, min;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 순번 입력칸 숫자만 허용
import 'package:file_picker/file_picker.dart';
import '../services/list_file_service.dart';
import '../services/list_position_service.dart';
import '../services/external_app.dart';
import 'run_counter_panel.dart';
import 'counter_box.dart';
import 'list_period_box.dart';
import 'target_name_field.dart';
import '../services/list_period.dart';
import '../services/run_counter_service.dart';
import 'styled_text_controller.dart';
import 'text_format_toolbox.dart';

/*
끝장 리스트(성공의 열쇠)와 알아차림 리스트가 함께 쓰는 사이드바 본체.
2026-11-25 사용자 지시 "모듈화·코드 크기 최적화·실행 속도 최적화로 다시 만들되 결과는 완전히 동일":
두 파일에 거의 같은 코드가 약 1,000줄씩 복사되어 있던 것을 이 파일 하나로 합쳤다.
- 리스트마다 다른 값(위치·색·문구·기본 파일명·파일 종류·🎯 유무)은 [ListSidebarSpec]에 둔다.
- 상태(항목·카운터·열린 파일·불러온 폴더)는 위젯마다 따로라 두 리스트가 서로 섞이지 않는다
  (flow-list-sidebars §1 "절대 공유하지 않는 것").
- 바깥에서 쓰는 이름(GoalListSidebar·AwarenessListSidebar·GoalItem·AwarenessItem)은 그대로다.
*/

/// 리스트 항목 한 개 (두 리스트 공통)
class ListSidebarItem {
  String text;
  bool collapsed = false; // 긴 항목 접기 상태 (파일 항목 블록의 [FOLDED] 줄로 저장)
  final GlobalKey id; // 각 항목의 고유 식별자 (GlobalKey: 마지막 선택 위치로 스크롤할 때 자리를 찾는다)
  // 글자마다 서식을 기억한다 (파일 항목 블록의 [SPAN] 줄로 저장)
  final StyledTextController controller; // 텍스트 꼬임 방지
  // 키보드 ↑↓로 선택을 옮길 때 이 항목 입력칸에 포커스를 준다 (v1.17.0)
  final FocusNode focusNode = FocusNode();

  ListSidebarItem({this.text = ""})
    : id = GlobalKey(),
      controller = StyledTextController(text: text);
}

/// 리스트마다 다른 화면 값 (flow-list-sidebars §1 표)
class ListSidebarSpec {
  /// 선택 항목 배경 = 선택 테두리 색([selectAccent])을 이만큼 투명하게 (v1.18.4 사용자 지시 "선택된 리스트 배경은 외곽 테두리 컬러로 투명 배경")
  static const double selectFillAlpha = 0.18;

  const ListSidebarSpec({
    required this.kind,
    required this.titleHint,
    required this.itemHint,
    required this.defaultFileName,
    required this.logName,
    required this.accent,
    required this.selectAccent,
    required this.panelAlpha,
    required this.dockRight,
  });

  /// 파일 형식·저장 폴더
  final ListFileKind kind;

  /// 제목 입력칸 힌트, 항목 입력칸 힌트
  final String titleHint;
  final String itemHint;

  /// 제목이 비었거나 예약어일 때 쓰는 파일명
  final String defaultFileName;

  /// 오류 로그에 쓰는 리스트 이름
  final String logName;

  /// 제목 글자·항목 그라데이션·순번 입력칸·접기 박스 색
  final Color accent;

  /// 선택한 항목 테두리 색 (v1.17.0 사용자 지시: 두 리스트가 서로의 accent를 쓴다 —
  /// 끝장 orangeAccent / 알아차림 blueAccent)
  final Color selectAccent;

  /// 패널 바탕(검정) 불투명도
  final int panelAlpha;

  /// true: 화면 오른쪽에 붙고 왼쪽 가장자리를 끌어 폭 조절(끝장 리스트)
  /// false: 화면 왼쪽에 붙고 오른쪽 가장자리를 끌어 폭 조절(알아차림 리스트)
  final bool dockRight;

  static const goal = ListSidebarSpec(
    kind: ListFileKind.goal,
    titleHint: "오늘의 스케줄",
    itemHint: "할 일 입력...",
    defaultFileName: '미정_스케줄',
    logName: '끝장 리스트',
    accent: Colors.blueAccent,
    selectAccent: Colors.orangeAccent,
    panelAlpha: 220,
    dockRight: true,
  );

  static const awareness = ListSidebarSpec(
    kind: ListFileKind.awareness,
    titleHint: "오늘의 알아차림",
    itemHint: "내용 입력...",
    defaultFileName: '미정_알아차림',
    logName: '알아차림 리스트',
    accent: Colors.orangeAccent,
    selectAccent: Colors.blueAccent,
    panelAlpha: 200,
    dockRight: false,
  );
}

class ListSidebar<T extends ListSidebarItem> extends StatefulWidget {
  const ListSidebar({
    super.key,
    required this.spec,
    required this.newItem,
    this.loadDirectory,
    required this.onLoadDirectoryChanged,
    required this.runRecords,
    required this.onRunRecordsChanged,
    this.onBringToFront,
    required this.onClose,
    required this.initialTitle,
    required this.initialItems,
    required this.onTitleChanged,
    required this.onItemsChanged,
    required this.initialFilePath,
    required this.onFilePathChanged,
    this.onSelectItem,
    this.selectedItem = '',
    this.onDeleteItem,
    this.period,
  });

  final ListSidebarSpec spec;

  /// 빈 항목 만들기 (GoalItem.new / AwarenessItem.new)
  final T Function({String text}) newItem;

  final VoidCallback onClose;
  final String initialTitle;
  final List<T> initialItems;
  final Function(String) onTitleChanged;
  final Function(List<T>) onItemsChanged;
  final String? initialFilePath;
  final Function(String?) onFilePathChanged;
  final Map<String, int> runRecords; // 실행 카운터 기록 (사이드바를 닫아도 유지되도록 main에서 보관)
  final VoidCallback onRunRecordsChanged;
  final VoidCallback? onBringToFront; // 패널 조작 시 다른 패널보다 위로 올림

  /// 기간 박스 값 (사이드바를 닫아도 유지되도록 main에서 보관). null이면 이 사이드바가 따로 갖는다.
  final ListPeriod? period;

  /// 이 리스트에서 마지막으로 불러온 폴더 (다른 리스트와 공유하지 않음)
  final String? loadDirectory;
  final Function(String?) onLoadDirectoryChanged;

  /// 🎯 메인 화면으로 보내기 (끝장 리스트만). null이면 🎯 버튼이 없다.
  final Function(String)? onSelectItem;

  /// 지금 메인 화면에 보내져 있는 항목 요약 ([sendSummary] 값, 없으면 ''). 그 항목의 🎯만 밝게 보인다.
  final String selectedItem;

  /// 🎯 켜짐(메인 화면에 보낸 항목) / 꺼짐 색 (2026-11-26 사용자 지시 "눌러 있는지 알 수 없다, 안 된 것은 더 어둡게")
  static const Color sendOnColor = Colors.greenAccent;

  /// 안쪽 가장자리 폭 조절 드래그 영역 폭.
  static const double edgeDragWidth = 15;
  static final Color sendOffColor = Colors.greenAccent.withValues(alpha: 0.3);
  static final Color sendOnBackground = Colors.greenAccent.withValues(
    alpha: 0.25,
  );

  /// 🎯로 메인 화면에 보내는 글: 첫 줄, 12자 넘으면 `12자...`
  static String sendSummary(String text) {
    final firstLine = text.trim().split('\n').first;
    return firstLine.length > 12
        ? "${firstLine.substring(0, 12)}..."
        : firstLine;
  }

  /// 항목 삭제 알림 (끝장 리스트만)
  final Function(String)? onDeleteItem;

  @override
  State<ListSidebar<T>> createState() => _ListSidebarState<T>();
}

class _ListSidebarState<T extends ListSidebarItem>
    extends State<ListSidebar<T>> {
  /// 제목 줄에서 목표 박스·서식 툴박스가 차지할 수 있는 최대 폭 (나머지는 제목)
  static const _targetMaxRatio = 0.48;
  static const _toolboxMaxRatio = 0.25;
  static const _toolboxMaxWidth = 160.0;

  /// 이 폭부터 동작 버튼을 정확히 가운데 둔다
  static const _balanceMinWidth = 480.0;

  late TextEditingController _titleController;
  late List<T> _items;
  late final ListPeriod _period = widget.period ?? ListPeriod();
  late final _targetNameController = TextEditingController(
    text: _period.targetName,
  );

  ListSidebarSpec get _spec => widget.spec;

  // 순번 직접 변경: 번호를 눌러 새 순번을 입력하고 엔터/포커스 이동/저장 시 그 위치로 옮긴다
  int? _numberEditIndex;
  static final Listenable _noTarget = ValueNotifier<int>(0);

  /// 항목 목록 스크롤 (스크롤바를 직접 붙이려고 갖는다).
  final ScrollController _listScroll = ScrollController();
  // 서식 툴박스가 바꿀 항목 (마지막으로 누른 항목). 순번이 바뀌어도 따라가도록 객체로 기억한다.
  T? _styleTarget;

  /// 선택 항목 테두리 불투명도
  static const double selectBorderAlpha = 0.6;

  // 목록 전체 키보드 포커스 (방향키를 받아 리스트 밖으로 나가지 않게 한다)
  final FocusNode _listFocus = FocusNode(debugLabel: 'listSidebarItems');

  static final Set<LogicalKeyboardKey> _arrowKeys = {
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  };

  // v1.18.6 사용자 지시 "작성된 리스트 박스 안 글자 위치를 키보드 상하좌우로 자유롭게 이동, 키보드로 다른 리스트 이동은
  // 하지 말아라" + 답 "글에서 좌우상하 이동키를 사용할 수 있게": 방향키는 쓰는 항목 글 안에서만 커서를 옮긴다
  // (글 입력칸이면 ignored → TextField가 처리. 맨 위·아래 줄에서도 다른 항목으로 가지 않는다).
  // 글 입력칸이 아닌 곳(접힌 항목·목록)에서는 앱의 방향 포커스 이동으로 리스트 밖에 나가지 않게 막는다.
  // (v1.17.0 "↑↓로 선택 항목을 이웃 항목으로"는 이 지시로 없앴다)
  KeyEventResult _onListKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final primary = FocusManager.instance.primaryFocus;
    final inText = _items.any((x) => identical(x.focusNode, primary));
    // v1.19.0 Home/End = 항목 글 전체의 맨 앞/맨 끝 (여러 줄이어도, 사용자 선택). Shift면 거기까지 선택.
    final end = event.logicalKey == LogicalKeyboardKey.end;
    if (end || event.logicalKey == LogicalKeyboardKey.home) {
      final context = primary?.context;
      if (!inText || context == null) return KeyEventResult.ignored;
      Actions.maybeInvoke(
        context,
        ExtendSelectionToDocumentBoundaryIntent(
          forward: end,
          collapseSelection: !HardwareKeyboard.instance.isShiftPressed,
        ),
      );
      return KeyEventResult.handled;
    }
    if (!_arrowKeys.contains(event.logicalKey)) return KeyEventResult.ignored;
    return inText ? KeyEventResult.ignored : KeyEventResult.handled;
  }

  // 2026-11-24 사용자 지시 "텍스트 및 아이콘 오토레이아웃": 사이드바 폭에 따라 글자·아이콘 크기를 함께 줄인다.
  // 폭 480 이상이면 1.0, 좁아질수록 비례해서 최소 0.7까지. build에서 폭을 계산할 때 갱신한다.
  double _uiScale = 1.0;
  double _sz(double base) => base * _uiScale;
  final TextEditingController _numberController = TextEditingController();
  final FocusNode _numberFocus = FocusNode();
  String? _currentFilePath;

  // 고정 픽셀 대신 화면 대비 비율로 관리하여 창 크기 조절 시 자동 대응
  double _widthRatio = 0.48;

  // 이 리스트의 작업 폴더: 마지막으로 불러온 폴더, 없으면 기본 폴더(FlowSchedules / FlowAwareness)
  Future<String> get _localPath async {
    final loadDirectory = widget.loadDirectory;
    if (loadDirectory != null && await Directory(loadDirectory).exists()) {
      return loadDirectory;
    }
    return (await ListFileService.directoryFor(_spec.kind)).path;
  }

  // 현재 화면의 모든 내용을 비우고 새로 시작하는 기능 (기존 데이터 삭제 아님)
  void _clearAll() {
    setState(() {
      _titleController.clear();
      // 기존 리스트의 컨트롤러들을 메모리에서 해제
      for (final item in _items) {
        item.controller.dispose();
        item.focusNode.dispose();
      }
      // 초기 상태(비어있는 항목 1개)로 리셋
      _items = [widget.newItem()];
      _numberEditIndex = null;
      _styleTarget = null;
      _currentFilePath = null;
      _period.clear();
      _targetNameController.clear();
      widget.runRecords.clear();
    });
    widget.onRunRecordsChanged();
    widget.onFilePathChanged(null);
    // 부모 위젯(main.dart)의 상태도 동기화
    widget.onTitleChanged("");
    widget.onItemsChanged(_items);
    widget.onSelectItem?.call(""); // 메인 화면에 떠있는 리스트 제거
  }

  // Windows 예약 파일명 (확장자 앞 이름이 이것이면 저장할 수 없다)
  static const _reservedNames = {
    'con', 'prn', 'aux', 'nul', //
    'com1', 'com2', 'com3', 'com4', 'com5', 'com6', 'com7', 'com8', 'com9',
    'lpt1', 'lpt2', 'lpt3', 'lpt4', 'lpt5', 'lpt6', 'lpt7', 'lpt8', 'lpt9',
  };

  ({String fileName, List<String> invalidCharacters}) _safeFileName(
    String title,
  ) {
    final invalidCharacters = <String>[];
    var fileName = title.trim();
    fileName = fileName.replaceAllMapped(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), (
      match,
    ) {
      invalidCharacters.add(_displayCharacter(match.group(0)!));
      return ' x';
    });

    if (RegExp(r'[. ]+$').hasMatch(fileName)) {
      invalidCharacters.add('파일명 끝의 점(.) 또는 공백');
      fileName = fileName.replaceFirst(RegExp(r'[. ]+$'), ' x');
    }

    if (fileName.toLowerCase().endsWith('.txt')) {
      fileName = fileName.substring(0, fileName.length - 4).trimRight();
    }

    final reserved = _reservedNames.contains(fileName.toLowerCase());
    if (fileName.isEmpty || reserved) {
      if (reserved) {
        invalidCharacters.add('Windows 예약 파일명 "$fileName"');
      }
      fileName = _spec.defaultFileName;
    }

    return (fileName: '$fileName.txt', invalidCharacters: invalidCharacters);
  }

  String _displayCharacter(String character) {
    switch (character) {
      case '\n':
        return r'\n (줄바꿈)';
      case '\r':
        return r'\r (캐리지 리턴)';
      case '\t':
        return r'\t (탭)';
      default:
        return character;
    }
  }

  void _syncItemTexts() {
    for (final item in _items) {
      item.text = item.controller.text;
    }
    widget.onItemsChanged(_items);
  }

  Future<void> _showSaveFailureDialog({
    required String path,
    required List<String> invalidCharacters,
    required Object error,
  }) async {
    if (!mounted) return;
    final characterText = invalidCharacters.isEmpty
        ? '파일명에 문제가 없는 경우 저장 폴더 권한 또는 파일 사용 여부를 확인해 주세요.'
        : invalidCharacters.toSet().join(', ');

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('저장 실패'),
        content: SelectableText(
          '저장 위치:\n$path\n\n문제 문자:\n$characterText\n\n오류:\n$error',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSaveSuccessDialog({
    required String path,
    required String fileName,
    required List<String> invalidCharacters,
    String? keptPath,
  }) async {
    if (!mounted) return;
    final conversionText = invalidCharacters.isEmpty
        ? '변환된 문자가 없습니다.'
        : invalidCharacters.toSet().join(', ');
    // 제목이 바뀌어 새 파일로 저장했으면 기존 파일이 그대로 있다고 알린다
    final keptText = keptPath == null
        ? ''
        : '\n\n제목이 바뀌어 새 파일로 저장했습니다.\n기존 파일은 그대로 있습니다:\n$keptPath';
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('저장 완료'),
        content: SelectableText(
          '파일명:\n$fileName\n\n저장 위치:\n$path\n\n자동 변환된 문자:\n$conversionText$keptText',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _openStorageFolder(path);
            },
            child: const Text('저장 폴더 열기'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  // 파일 저장 기능
  Future<void> _saveToFile() async {
    var savePath = '';
    var invalidCharacters = <String>[];
    try {
      _applyNumberEdit(); // 순번 입력 중에 저장을 눌러도 순번을 먼저 반영
      _syncItemTexts();
      final path = await _localPath;
      final result = _safeFileName(_titleController.text);
      final fileName = result.fileName;
      invalidCharacters = result.invalidCharacters;
      // 제목이 열린 파일 이름과 다르면 같은 폴더에 제목 이름으로 새 파일을 만들고 기존 파일은 둔다
      final previousPath = _currentFilePath;
      final file = File(
        ListFileService.saveTargetPath(
          currentFilePath: previousPath,
          directory: path,
          fileName: fileName,
        ),
      );
      final keptPath = previousPath != null && previousPath != file.path
          ? previousPath
          : null;
      savePath = file.path;
      // 2026-11-30 사용자 지시: 숫자가 바뀐 카운터만 날짜를 오늘로
      final savedPeriod = _period.toSave(
        runTotal: RunCounterService.total(widget.runRecords),
        now: DateTime.now(),
      );
      final content = ListFileService.serialize(
        kind: _spec.kind,
        title: _titleController.text,
        items: _items.map((item) => item.controller.text).toList(),
        collapsed: _items.map((item) => item.collapsed).toList(),
        spans: _items.map((item) => item.controller.spans).toList(),
        runRecords: widget.runRecords,
        period: savedPeriod,
      );

      await file.writeAsString(content, flush: true);
      _currentFilePath = file.path;
      _period.markSaved(savedPeriod);
      if (mounted) setState(() {});
      widget.onFilePathChanged(file.path);
      widget.onItemsChanged(_items);
      _savePosition(); // 순서·글이 바뀐 채 저장되면 위치도 맞춘다
      if (mounted) {
        await _showSaveSuccessDialog(
          path: file.path,
          fileName: file.path.split(RegExp(r'[/\\]')).last,
          invalidCharacters: invalidCharacters,
          keptPath: keptPath,
        );
      }
    } on FileSystemException catch (error) {
      debugPrint("${_spec.logName} 저장 실패: $error");
      await _showSaveFailureDialog(
        path: savePath,
        invalidCharacters: invalidCharacters,
        error: error,
      );
    }
  }

  /// 접기·펼치기 상태를 바꾸고, 열린 파일이 있으면 그 파일의 접힘 표시도 바로 고친다.
  /// 저장 버튼을 누르지 않고 앱을 닫았다 다시 열어도 사용자가 정한 상태가 유지된다.
  /// 디스크의 제목·항목·카운터는 그대로 두고 접힘 표시만 바꾼다(저장 안 한 편집은 섞지 않음).
  Future<void> _foldWrite = Future.value();

  /// 리스트에 내용(제목 또는 항목 글)이 하나라도 있는지.
  bool get _hasContent =>
      _titleController.text.trim().isNotEmpty ||
      _items.any((item) => item.controller.text.trim().isNotEmpty);
  bool _lastHasContent = false;

  /// 2026-11-26 사용자 지시: 내용이 없거나 불러온(저장한) 파일이 없으면 실행 누적 화살표를 멈춘다.
  bool get _runCounterEnabled {
    _lastHasContent = _hasContent;
    return _currentFilePath != null && _lastHasContent;
  }

  static DateTime? _fileSavedDate(String? path) {
    if (path == null) return null;
    final file = File(path);
    return file.existsSync() ? file.lastModifiedSync() : null;
  }

  void _setCollapsed(T item, bool collapsed) {
    setState(() => item.collapsed = collapsed);
    final path = _currentFilePath;
    if (path == null) return;
    final screenItems = [
      for (final it in _items)
        (text: it.controller.text, collapsed: it.collapsed),
    ];
    // 여러 번 빨리 눌러도 파일 쓰기가 겹치지 않게 순서대로 실행한다
    _foldWrite = _foldWrite.then((_) async {
      try {
        final file = File(path);
        if (!await file.exists()) return;
        final updated = ListFileService.applyFoldState(
          await file.readAsString(),
          kind: _spec.kind,
          screenItems: screenItems,
        );
        // 접기·펼치기는 저장이 아니므로 파일 수정 시각(예전 파일의 카운터 날짜)을 그대로 둔다
        final savedAt = await file.lastModified();
        await file.writeAsString(updated, flush: true);
        await file.setLastModified(savedAt);
      } on FileSystemException catch (error) {
        debugPrint("${_spec.logName} 접기 상태 저장 실패: $error");
      }
    });
  }

  // 불러오기 기능 (파일 선택 후 앱에 반영)
  Future<void> _loadFromFile() async {
    final path = await _localPath;
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      initialDirectory: ListFileService.pickerInitialDirectory(path),
      type: FileType.custom,
      allowedExtensions: ['txt'],
    );

    final selectedPath = result?.files.single.path;
    if (selectedPath != null) {
      final file = File(selectedPath);
      final data = ListFileService.parse(
        await file.readAsString(),
        kind: _spec.kind,
      );
      final savedDate = await file.lastModified();

      setState(() {
        _items.clear();
        _styleTarget = null;
        widget.runRecords
          ..clear()
          ..addAll(data.runRecords);
        _period
          ..setFrom(data.period ?? ListPeriod())
          ..startTracking(
            runTotal: RunCounterService.total(data.runRecords),
            fileDate: savedDate,
          );
        _targetNameController.text = _period.targetName;
        if (data.title != null) _titleController.text = data.title!;
        for (var i = 0; i < data.items.length; i++) {
          final itemText = data.items[i];
          _items.add(
            widget.newItem(text: itemText)
              ..controller.text = itemText
              ..collapsed = data.collapsed[i]
              ..controller.spans = data.spans[i],
          );
        }

        if (_items.isEmpty) _items.add(widget.newItem());
        _currentFilePath = file.path;
        widget.onFilePathChanged(file.path);
        widget.onItemsChanged(_items);
      });
      widget.onLoadDirectoryChanged(file.parent.path);
      widget.onRunRecordsChanged();
      widget.onSelectItem?.call("");
      if (_listScroll.hasClients) _listScroll.jumpTo(0);
      await _restorePosition();
    }
  }

  /// 항목을 선택 상태로 하고, 열린 파일이 있으면 그 파일의 마지막 선택 위치로 기억한다 (v1.19.0)
  void _select(T item) {
    if (identical(_styleTarget, item)) return;
    setState(() => _styleTarget = item);
    _savePosition();
  }

  void _savePosition() {
    final path = _currentFilePath, item = _styleTarget;
    final index = item == null ? -1 : _items.indexOf(item);
    if (path == null || index < 0) return;
    ListPositionService.save(path, index, item!.controller.text);
  }

  /// 위치로 스크롤할 때 선택 항목을 놓을 자리 (0 = 맨 위, 1 = 맨 아래)
  static const double restoreAlignment = 0.3;

  /// 마지막에 선택했던 항목을 선택 상태로 하고 그 자리로 스크롤한다. 순서는 바꾸지 않는다.
  Future<void> _restorePosition() async {
    final path = _currentFilePath;
    if (path == null) return;
    final items = _items;
    final index = await ListPositionService.load(path, [
      for (final item in items) item.controller.text,
    ]);
    // 읽는 동안 다른 파일을 열었거나 사용자가 이미 골랐으면 그대로 둔다
    if (index == null || !mounted || _currentFilePath != path) return;
    if (_styleTarget != null || index >= _items.length) return;
    final target = _items[index];
    setState(() => _styleTarget = target);
    // 항목 높이가 제각각이라 먼저 비율로 어림해 뛰고, 보일 때까지 한 화면씩 다가간다
    for (var step = 0; step <= _items.length; step++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !identical(_styleTarget, target)) return;
      final found = target.id.currentContext;
      if (found != null && found.mounted) {
        await Scrollable.ensureVisible(found, alignment: restoreAlignment);
        return;
      }
      if (!_listScroll.hasClients) return;
      final pos = _listScroll.position;
      final firstBuilt = _items.indexWhere((x) => x.id.currentContext != null);
      final to = step == 0
          ? pos.maxScrollExtent * index / _items.length
          : pos.pixels +
                (index < firstBuilt ? -1 : 1) * pos.viewportDimension;
      _listScroll.jumpTo(to.clamp(0.0, pos.maxScrollExtent));
      setState(() {});
    }
  }

  // 폴더관리 기능 (윈도우 탐색기 열기)
  Future<void> _openStorageFolder([String? filePath]) async {
    final folderPath = filePath == null
        ? await _localPath
        : Directory(filePath).parent.path;
    await ExternalApp.open('explorer.exe', [folderPath.replaceAll('/', '\\')]);
  }

  @override
  void dispose() {
    // 리스너를 먼저 떼어 dispose 중 포커스 해제로 setState가 불리지 않게 한다
    _numberFocus.removeListener(_onNumberFocusChanged);
    _numberFocus.dispose();
    _numberController.dispose();
    _listScroll.dispose();
    _listFocus.dispose();
    _targetNameController.dispose();
    super.dispose();
  }

  void _onNumberFocusChanged() {
    if (!_numberFocus.hasFocus) _applyNumberEdit();
  }

  void _startNumberEdit(int index) {
    setState(() {
      _numberEditIndex = index;
      _numberController.text = '${index + 1}';
      _numberController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _numberController.text.length,
      );
    });
  }

  /// 입력한 순번 위치로 항목을 옮기고 나머지 순번은 자동으로 밀린다.
  /// 범위를 벗어나면 맨 앞(1) 또는 맨 뒤로, 숫자가 아니면 그대로 둔다.
  void _applyNumberEdit() {
    final from = _numberEditIndex;
    if (from == null || !mounted) return;
    final target = int.tryParse(_numberController.text.trim());
    setState(() {
      _numberEditIndex = null;
      _styleTarget = null;
      if (target != null && from < _items.length) {
        final to = (target - 1).clamp(0, _items.length - 1);
        if (to != from) {
          final moved = _items.removeAt(from);
          _items.insert(to, moved);
        }
      }
    });
    widget.onItemsChanged(_items);
  }

  @override
  void initState() {
    super.initState();
    _numberFocus.addListener(_onNumberFocusChanged);
    _titleController = TextEditingController(text: widget.initialTitle);
    _items = widget.initialItems;
    _currentFilePath = widget.initialFilePath;
    // 닫았다 다시 연 사이드바는 main의 기간이 날짜·기준 숫자를 이미 갖고 있다
    if (_currentFilePath != null && !_period.datesKnown) {
      _period.startTracking(
        runTotal: RunCounterService.total(widget.runRecords),
        fileDate: _fileSavedDate(_currentFilePath),
      );
    }

    _restorePosition(); // 닫았다 다시 연 사이드바도 마지막 선택 위치로
    _titleController.addListener(() {
      widget.onTitleChanged(_titleController.text);
      // 제목이 비었다/생겼다가 바뀔 때만 다시 그려 실행 화살표 켜짐을 맞춘다
      if (mounted && _hasContent != _lastHasContent) setState(() {});
    });
  }

  void _moveUp(int index) {
    if (index > 0) {
      setState(() {
        final item = _items.removeAt(index);
        _items.insert(index - 1, item);
      });
    }
  }

  void _moveDown(int index) {
    if (index < _items.length - 1) {
      setState(() {
        final item = _items.removeAt(index);
        _items.insert(index + 1, item);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenW = MediaQuery.of(context).size.width;
    double screenH = MediaQuery.of(context).size.height;

    // 기본 폭은 화면의 48%(두 패널이 나란히 보이는 크기)이고,
    // 드래그하면 화면 끝까지 확장할 수 있다. 최소 폭은 기존 기준을 유지한다.
    final double defaultPanelWidth = screenW * 0.48;
    final double minPanelWidth = defaultPanelWidth < 160.0
        ? defaultPanelWidth
        : 160.0;
    final double maxPanelWidth = screenW;
    double currentWidth = (screenW * _widthRatio).clamp(
      minPanelWidth,
      maxPanelWidth,
    );
    _uiScale = (currentWidth / 480).clamp(0.7, 1.0);

    double minSide = screenW < screenH ? screenW : screenH;
    double responsiveFontSize = (minSide * 0.03).clamp(11.0, 18.0);

    final dockRight = _spec.dockRight;
    const edgeSide = BorderSide(color: Colors.white12, width: 1.5);
    // 제목 줄의 안쪽 폭 (좌우 여백 15씩 뺀 값)
    final rowWidth = max(0.0, currentWidth - 30);
    // 버튼이 화면 가운데 오도록 X 반대쪽을 비운다. 좁으면 버튼 자리를 먼저 준다.
    final closeBalance = currentWidth >= _balanceMinWidth
        ? kMinInteractiveDimension
        : 0.0;
    final closeButton = IconButton(
      icon: const Icon(Icons.close, color: Colors.white70),
      onPressed: widget.onClose,
    );
    return Listener(
      onPointerDown: (_) => widget.onBringToFront?.call(),
      child: Align(
        // 끝장 리스트는 화면 오른쪽, 알아차림 리스트는 왼쪽에 고정
        alignment: dockRight ? Alignment.centerRight : Alignment.centerLeft,
        child: SizedBox(
          width: currentWidth,
          height: double.infinity,
          child: Stack(
            children: [
              // 1. 사이드바 메인 컨테이너 (붙은 쪽 끝 고정)
              Positioned(
                right: dockRight ? 0 : null,
                left: dockRight ? null : 0,
                top: 0,
                bottom: 0,
                width: currentWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(_spec.panelAlpha),
                    border: dockRight
                        ? const Border(left: edgeSide)
                        : const Border(right: edgeSide),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        // 2026-11-30 사용자 지시: 동작 버튼은 닫기(X) 줄 가운데, X는 화면 바깥쪽 끝
                        child: Row(
                          children: [
                            if (dockRight)
                              SizedBox(width: closeBalance)
                            else
                              closeButton,
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  _buildActionButton(
                                    Icons.note_add,
                                    "새로만들기",
                                    _clearAll,
                                    Colors.purpleAccent,
                                  ),
                                  _buildActionButton(
                                    Icons.save,
                                    "저장",
                                    _saveToFile,
                                    Colors.blueAccent,
                                  ),
                                  _buildActionButton(
                                    Icons.file_open,
                                    "불러오기",
                                    _loadFromFile,
                                    Colors.greenAccent,
                                  ),
                                  _buildActionButton(
                                    Icons.folder,
                                    "폴더관리",
                                    _openStorageFolder,
                                    Colors.orangeAccent,
                                  ),
                                ],
                              ),
                            ),
                            if (dockRight)
                              closeButton
                            else
                              SizedBox(width: closeBalance),
                          ],
                        ),
                      ),
                      // 2026-11-29 사용자 지시: 닫기 줄과 제목 입력칸 사이에 기간 박스
                      Padding(
                        padding: const EdgeInsets.fromLTRB(15, 10, 15, 0),
                        child: ListPeriodBox(
                          period: _period,
                          accent: _spec.accent,
                          scale: _uiScale,
                          onChanged: () => setState(() {}),
                          // 2026-11-30 사용자 지시: 문구 → 실행·누적
                          headerTrailing: [
                            RunCounterPanel(
                              savedDate: _period.runDate,
                              enabled: _runCounterEnabled,
                              runRecords: widget.runRecords,
                              onRecordsChanged: widget.onRunRecordsChanged,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(15, 10, 15, 0),
                        // 2026-11-30 사용자 지시: 제목 → 목표 박스 → 글자 서식 툴박스 한 줄
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _titleController,
                                maxLines: null,
                                keyboardType: TextInputType.multiline,
                                style: TextStyle(
                                  color: _spec.accent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: _sz(
                                    responsiveFontSize.clamp(12.0, 16.0),
                                  ),
                                ),
                                decoration: InputDecoration(
                                  hintText: _spec.titleHint,
                                  hintStyle: TextStyle(
                                    color: Colors.white54,
                                    fontSize: _sz(
                                      responsiveFontSize.clamp(11.0, 14.0),
                                    ),
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: true,
                                  fillColor: Colors.white.withAlpha(10),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: rowWidth * _targetMaxRatio,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: CounterBox(
                                  label: '목표',
                                  labelTrailing: TargetNameField(
                                    controller: _targetNameController,
                                    onChanged: (text) =>
                                        _period.targetName = text,
                                  ),
                                  valueLabel: '누적 ',
                                  value: _period.target,
                                  savedDate: _period.targetDate,
                                  enabled: _runCounterEnabled,
                                  upTooltip: '목표 누적 늘리기',
                                  downTooltip: '목표 누적 줄이기',
                                  onChange: (delta) => setState(
                                    () => _period.changeTarget(delta),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              // 목록을 열어도 제목 자리가 남게 폭을 묶는다
                              constraints: BoxConstraints(
                                maxWidth: min(
                                  _toolboxMaxWidth * _uiScale,
                                  rowWidth * _toolboxMaxRatio,
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                // 툴박스를 눌러도 항목 입력칸의 포커스·선택이 풀리지 않게 한다
                                child: TextFieldTapRegion(
                                  child: ListenableBuilder(
                                    // 글자 선택이 바뀌면 툴박스 상태(켜짐·지금 서식)를 다시 그린다
                                    listenable:
                                        _styleTarget?.controller ?? _noTarget,
                                    builder: (context, _) => TextFormatToolbox(
                                      style: _styleTarget?.controller
                                          .styleAtRange(),
                                      scale: _uiScale,
                                      onChanged: (edit) {
                                        final changed =
                                            _styleTarget?.controller
                                                .applyToRange(edit) ??
                                            false;
                                        if (changed) setState(() {});
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Divider(
                        color: Colors.white24,
                        indent: 20,
                        endIndent: 20,
                      ),
                      // 2026-11-28 사용자 지시 "스크롤바도 같은 왼쪽 끝으로 이동":
                      // 스크롤바는 폭 조절 드래그 영역의 반대편(화면 바깥쪽 가장자리)에
                      // 둔다. 끝장=오른쪽, 알아차림=왼쪽. 세로 스크롤바는 글 방향이
                      // rtl이면 왼쪽에 붙으므로 Scrollbar만 rtl로 감싸고 목록은 ltr로 되돌린다.
                      Expanded(
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(
                            context,
                          ).copyWith(scrollbars: false),
                          child: Directionality(
                            textDirection: dockRight
                                ? TextDirection.ltr
                                : TextDirection.rtl,
                            child: Scrollbar(
                              controller: _listScroll,
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Focus(
                                  focusNode: _listFocus,
                                  onKeyEvent: _onListKey,
                                  child: ListView.builder(
                                    controller: _listScroll,
                                    itemCount: _items.length,
                                    itemBuilder: (context, index) {
                                      return _buildBubbleItem(
                                        index,
                                        _items[index].id,
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. 안쪽 가장자리 드래그 조작 영역 (화면 안쪽으로 끌면 폭이 늘어남)
              Positioned(
                left: dockRight ? 0 : null,
                right: dockRight ? null : 0,
                top: 0,
                bottom: 0,
                width: ListSidebar.edgeDragWidth,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeLeftRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) => widget.onBringToFront?.call(),
                    onHorizontalDragUpdate: ((details) {
                      setState(() {
                        // 오른쪽 패널은 왼쪽(-dx)으로, 왼쪽 패널은 오른쪽(+dx)으로 끌면 폭이 늘어남
                        final grow = dockRight
                            ? -details.delta.dx
                            : details.delta.dx;
                        double newWidth = (currentWidth + grow).clamp(
                          minPanelWidth,
                          maxPanelWidth,
                        );
                        _widthRatio = newWidth / screenW;
                      });
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String label,
    VoidCallback onPressed,
    Color color,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: _sz(14), color: Colors.white),
      label: Text(
        label,
        style: TextStyle(fontSize: _sz(12), color: Colors.white),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.3),
        padding: EdgeInsets.symmetric(horizontal: _sz(12), vertical: _sz(8)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildBubbleItem(int index, Key key) {
    final item = _items[index];
    final selected = identical(item, _styleTarget);
    final selectFill = _spec.selectAccent.withValues(
      alpha: ListSidebarSpec.selectFillAlpha,
    );

    return Container(
      key: key,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      padding: const EdgeInsets.fromLTRB(15, 5, 15, 5),
      decoration: BoxDecoration(
        // 선택 항목은 테두리 색을 투명하게 깐 배경 (v1.18.4)
        gradient: LinearGradient(
          colors: selected
              ? [selectFill, selectFill]
              : [Colors.blueGrey.withAlpha(40), _spec.accent.withAlpha(40)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(30),
        // 서식 툴박스가 바꿀 항목은 테두리를 강조한다
        border: Border.all(
          color: identical(item, _styleTarget)
              ? _spec.selectAccent.withValues(alpha: selectBorderAlpha)
              : Colors.white10,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildNumberBadge(index),
          const SizedBox(width: 10),
          Expanded(child: _buildItemText(item, index)),
        ],
      ),
    );
  }

  // 순번 표시: 누르면 숫자 입력칸으로 바뀐다
  Widget _buildNumberBadge(int index) {
    if (_numberEditIndex == index) {
      final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _spec.accent),
      );
      return SizedBox(
        width: _sz(40),
        child: TextField(
          controller: _numberController,
          focusNode: _numberFocus,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: _sz(12), color: Colors.white),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 6),
            filled: true,
            fillColor: Colors.white24,
            border: border,
            focusedBorder: border,
          ),
          onSubmitted: (_) => _applyNumberEdit(),
        ),
      );
    }
    return Tooltip(
      message: '눌러서 순번 변경',
      child: InkWell(
        onTap: () => _startNumberEdit(index),
        customBorder: const CircleBorder(),
        child: CircleAvatar(
          radius: _sz(12),
          backgroundColor: Colors.white24,
          child: Text(
            "${index + 1}",
            style: TextStyle(fontSize: _sz(12), color: Colors.white),
          ),
        ),
      ),
    );
  }

  // 항목 내용: 위 도구 줄(왼쪽 ↑↓(🎯) · 가운데 접기/펼치기 · 오른쪽 +−) 아래에 글을 둔다 (2026-11-24)
  Widget _buildItemText(T item, int index) {
    // 불러온 항목 글자도 사이드바 폭에 맞춰 함께 줄어든다
    // 글자별 서식은 컨트롤러가 입힌다 (선택한 글자만 바뀜)
    final textStyle = TextStyle(color: Colors.white, fontSize: _sz(14));
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: item.controller.styledSpan(textStyle),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout(maxWidth: constraints.maxWidth);
        final isLong = painter.didExceedMaxLines;
        painter.dispose();
        final collapsed = isLong && item.collapsed;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildItemToolbar(item, index, isLong),
            if (collapsed)
              // 접힌 상태: 첫 줄만 보이고, 누르면 펼쳐서 편집한다
              GestureDetector(
                onTap: () {
                  _select(item);
                  _setCollapsed(item, false);
                },
                child: SizedBox(
                  width: double.infinity,
                  child: Text.rich(
                    item.controller.styledSpan(
                      textStyle,
                      displayText: item.controller.text.replaceAll('\n', ' '),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
            else
              // 포커스를 받으면(클릭·드래그 선택) 서식 툴박스 대상이 된다
              Focus(
                onFocusChange: (focused) {
                  if (focused) _select(item);
                },
                child: TextField(
                  controller: item.controller,
                  focusNode: item.focusNode,
                  onTap: () => _select(item),
                  onChanged: (val) {
                    // 입력 중 한 줄을 넘으면 접기 버튼이 나타나도록 다시 그린다
                    setState(() => item.text = val);
                    widget.onItemsChanged(_items);
                  },
                  maxLines: null,
                  style: textStyle,
                  decoration: InputDecoration(
                    hintText: _spec.itemHint,
                    hintStyle: const TextStyle(color: Colors.white38),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // 항목 위 도구 줄 (2026-11-24 사용자 지시: 오른쪽 +,-,… 묶음을 없애고 접기/펼치기 버튼 좌우에 배치).
  // 가운데 칸은 폭을 고정해 긴 항목이 아니어도 버튼 위치가 같고, 좁으면 양쪽 묶음만 줄어든다.
  Widget _buildItemToolbar(T item, int index, bool isLong) {
    return Row(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _iconBtn(
                  Icons.arrow_upward,
                  Colors.orangeAccent,
                  () => _moveUp(index),
                  '위로 이동',
                ),
                _iconBtn(
                  Icons.arrow_downward,
                  Colors.orangeAccent,
                  () => _moveDown(index),
                  '아래로 이동',
                ),
                // 🎯 메인 화면으로 보내기는 끝장 리스트에만 있다
                if (widget.onSelectItem != null) _buildSendButton(item),
              ],
            ),
          ),
        ),
        SizedBox(width: 50, child: Center(child: _buildFoldBox(item, isLong))),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _iconBtn(
                  Icons.add_circle_outline,
                  Colors.blueAccent,
                  () => _addItem(index),
                  '아래에 항목 추가',
                ),
                _iconBtn(
                  Icons.remove_circle_outline,
                  Colors.white38,
                  () => _handleDelete(index),
                  '항목 삭제',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 접기/펼치기 칸 (2026-11-24 사용자 지시): 접을 수 있든 없든 항상 색이 있는 사각형 테두리 박스를 보이고,
  // 접을 수 있는(한 줄을 넘는) 항목일 때만 박스 안에 방향 모양(^ 접기 / v 펼치기)을 넣고 눌린다.
  Widget _buildFoldBox(T item, bool isLong) {
    final color = _spec.accent;
    final box = Container(
      width: _sz(24),
      height: _sz(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isLong ? 0.25 : 0.08),
        border: Border.all(
          color: color.withValues(alpha: isLong ? 0.9 : 0.35),
          width: 1.2,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: isLong
          ? Icon(
              item.collapsed
                  ? Icons.keyboard_arrow_down
                  : Icons.keyboard_arrow_up,
              size: _sz(18),
              color: Colors.white,
            )
          : null,
    );
    if (!isLong) return box;
    return Tooltip(
      message: item.collapsed ? '펼치기' : '접기',
      child: InkWell(
        onTap: () => _setCollapsed(item, !item.collapsed),
        borderRadius: BorderRadius.circular(4),
        child: box,
      ),
    );
  }

  Widget _iconBtn(
    IconData icon,
    Color color,
    VoidCallback onPressed,
    String tooltip,
  ) {
    return IconButton(
      icon: Icon(icon, color: color, size: _sz(18)),
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
  }

  void _sendToMain(T item) {
    if (item.text.trim().isNotEmpty) {
      widget.onSelectItem?.call(ListSidebar.sendSummary(item.text));
    }
  }

  /// 🎯 버튼: 메인 화면에 보낸 항목이면 밝은 초록 + 둥근 배경, 아니면 어둡게
  Widget _buildSendButton(T item) {
    final sent =
        widget.selectedItem.isNotEmpty &&
        item.text.trim().isNotEmpty &&
        ListSidebar.sendSummary(item.text) == widget.selectedItem;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: sent ? ListSidebar.sendOnBackground : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: _iconBtn(
        Icons.gps_fixed,
        sent ? ListSidebar.sendOnColor : ListSidebar.sendOffColor,
        () => _sendToMain(item),
        '메인 화면으로 보내기',
      ),
    );
  }

  void _addItem(int index) {
    setState(() {
      _items.insert(index + 1, widget.newItem());
    });
    widget.onItemsChanged(_items);
  }

  void _handleDelete(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          if (_items.length > 1) {
            if (identical(_items[index], _styleTarget)) _styleTarget = null;
            _items[index].controller.dispose();
            _items[index].focusNode.dispose();
            _items.removeAt(index);
          } else {
            _items[0].controller.clear();
            _items[0].text = "";
          }
        });
        widget.onItemsChanged(_items);
        widget.onDeleteItem?.call("deleted");
      }
    });
  }
}
