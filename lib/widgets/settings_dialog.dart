import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io'; 
import 'package:path_provider/path_provider.dart'; 
import 'package:path/path.dart' as p; 
import 'package:flutter/services.dart';
import 'settings/transparency_slider.dart';
import 'settings/focus_text_dialog.dart';
import '../app_version.dart';
import '../services/trip_background_settings.dart';
import '../trip_url/url_list_dialog.dart';
import 'modes/trip_frame.dart';

class SettingsDialog extends StatefulWidget {
  final int initialMaxSeconds;
  final String initialGlowMessage;
  final bool initialIsAlarmOn;
  final String initialBgVideoPath;
  final double initialPlaybackSpeed;
  final double initialBgOpacity;
  final double initialUiOpacity;
  final LogicalKeyboardKey? initialTargetKey;
  final bool initialFocusModeOn;
  final TripBackground initialTrip;
  
  final Function({
    int? newSeconds, 
    String? newMessage, 
    bool? newAlarm, 
    String? newPath, 
    double? newSpeed, 
    double? newBgOpacity, 
    double? newUiOpacity,
    LogicalKeyboardKey? newKey,
    bool? newFocusMode,
    TripBackground? newTrip,
  }) onApply;

  /// 여행배경 '배경' 버튼을 URL 모드에서 눌렀을 때 — 지금 URL을 멈추고 목록 첫 주소부터 다시 (v1.21.0)
  final VoidCallback? onRestartTrip;

  /// 여행배경 반영 버튼 글자 (v1.21.0 사용자 지시 "여행배경 반영 버튼을 이름을 배경으로 변경")
  static const String tripApplyLabel = '배경';

  const SettingsDialog({
    super.key,
    required this.initialMaxSeconds,
    required this.initialGlowMessage,
    required this.initialIsAlarmOn,
    required this.initialBgVideoPath,
    required this.initialPlaybackSpeed,
    required this.initialBgOpacity,
    required this.initialUiOpacity,
    required this.initialTargetKey,
    this.initialFocusModeOn = false,
    this.initialTrip = TripBackground.none,
    required this.onApply,
    this.onRestartTrip,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late TextEditingController _hourController;
  late TextEditingController _minController;
  late TextEditingController _secController;
  late TextEditingController _messageController;
  late bool _isAlarmOn;
  late String _bgVideoPath;
  late double _playbackSpeed;
  late double _bgOpacity;
  late double _uiOpacity;
  LogicalKeyboardKey? _tempTargetKey;
  late bool _focusModeOn;
  late TripBackground _trip;
  late TripBackground _appliedTrip = widget.initialTrip; // 앱에 적용된 값
  final FocusNode _keyFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _hourController = TextEditingController(text: (widget.initialMaxSeconds ~/ 3600).toString());
    _minController = TextEditingController(text: ((widget.initialMaxSeconds % 3600) ~/ 60).toString());
    _secController = TextEditingController(text: (widget.initialMaxSeconds % 60).toString());
    _messageController = TextEditingController(text: widget.initialGlowMessage);
    _isAlarmOn = widget.initialIsAlarmOn;
    _bgVideoPath = widget.initialBgVideoPath;
    _playbackSpeed = widget.initialPlaybackSpeed;
    _bgOpacity = widget.initialBgOpacity;
    _uiOpacity = widget.initialUiOpacity;
    _tempTargetKey = widget.initialTargetKey;
    _focusModeOn = widget.initialFocusModeOn;
    _trip = widget.initialTrip;
    _keyFocusNode.requestFocus();
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minController.dispose();
    _secController.dispose();
    _messageController.dispose();
    _keyFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey[900],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      title: const Text("⚙️ 개별 설정 관리", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BackgroundTransparencySlider(
                title: "앱 배경 투명도 (바탕화면 투과)",
                currentOpacity: _bgOpacity,
                onChanged: (val) {
                  setState(() => _bgOpacity = val);
                  widget.onApply(newBgOpacity: val);
                },
              ),
              const SizedBox(height: 15),
              BackgroundTransparencySlider(
                title: "UI 요소 투명도 (숫자/버튼 등)",
                currentOpacity: _uiOpacity,
                onChanged: (val) {
                  setState(() => _uiOpacity = val);
                  widget.onApply(newUiOpacity: val);
                },
              ),
              const SizedBox(height: 25),

              _buildSection("타이머 시간 설정 (시:분:초)", [
                Expanded(child: _buildField(_hourController, "시")),
                _colon(),
                Expanded(child: _buildField(_minController, "분")),
                _colon(),
                Expanded(child: _buildField(_secController, "초")),
                const SizedBox(width: 10),
                _reflectBtn("시간 반영", () {
                  int total = (int.tryParse(_hourController.text) ?? 0) * 3600 + (int.tryParse(_minController.text) ?? 0) * 60 + (int.tryParse(_secController.text) ?? 0);
                  widget.onApply(newSeconds: total > 0 ? total : widget.initialMaxSeconds);
                }),
              ]),

              _buildSection("표시 메시지 설정", [
                Expanded(child: _buildField(_messageController, "메시지 내용")),
                const SizedBox(width: 10),
                _reflectBtn("문구 반영", () => widget.onApply(newMessage: _messageController.text)),
              ]),

              _buildSection("PC 배경 파일 선택", [
                ElevatedButton.icon(onPressed: _pickBgFile, icon: const Icon(Icons.folder_open, size: 16), label: const Text("파일 찾기"), style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700])),
                const SizedBox(width: 8),
                if (_bgVideoPath.isNotEmpty) IconButton(icon: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 20), onPressed: () => setState(() => _bgVideoPath = "")),
                const Spacer(),
                _reflectBtn("배경 반영", () => widget.onApply(newPath: _bgVideoPath)),
              ]),
              
              if (_bgVideoPath.isNotEmpty) ...[
                Padding(padding: const EdgeInsets.only(top: 5), child: Text("📂 ${p.basename(_bgVideoPath)}", style: const TextStyle(color: Colors.blueAccent, fontSize: 11))),
                const SizedBox(height: 10),
                _buildSection("동영상 재생 속도", [
                  _speedBtn("느리게", 0.5), const SizedBox(width: 8), _speedBtn("보통", 1.0), const SizedBox(width: 8), _speedBtn("빠르게", 2.0),
                  const Spacer(),
                  _reflectBtn("속도 반영", () => widget.onApply(newSpeed: _playbackSpeed)),
                ]),
              ],

              // 2026-12-07: PC 배경과 같은 구조. 고른 영상은 Trip 모드 비행기 창문 안에서 재생된다
              // v1.17.0: 폴더 = 폴더 안 영상 전부(이름순), 파일 = 고른 파일들(여러 개 가능)을 차례로 이어서 재생
              // v1.18.0 사용자 지시 "영상설정 URL·파일 모드 2개, 선택해서 사용": 모드 선택 → 파일 모드는 파일·폴더,
              // URL 모드는 URL 버튼('URL 링크 추가' 창, 한 줄에 주소 하나, 위→아래 차례로 연속 재생). 두 목록은 따로 기억.
              Text("TripView 영상 (Trip 모드 창문 안)", style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(children: [
                _tripModeChip('파일 모드', TripSource.file, Icons.movie_outlined, const ValueKey('tripModeFile')),
                const SizedBox(width: 8),
                _tripModeChip('URL 모드', TripSource.url, Icons.link, const ValueKey('tripModeUrl')),
                const Spacer(),
                _reflectBtn(SettingsDialog.tripApplyLabel, _applyTrip, key: const ValueKey('tripApplyButton')),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                if (_trip.mode == TripSource.file) ...[
                  ElevatedButton.icon(key: const ValueKey('tripBgButton'), onPressed: _pickTripFiles, icon: const Icon(Icons.flight, size: 16), label: const Text("파일"), style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700])),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(key: const ValueKey('tripFolderButton'), onPressed: _pickTripFolder, icon: const Icon(Icons.folder_open, size: 16), label: const Text("폴더"), style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700])),
                ] else
                  ElevatedButton.icon(key: const ValueKey('tripUrlButton'), onPressed: _editTripUrls, icon: const Icon(Icons.add_link, size: 16), label: const Text("URL"), style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700])),
                const SizedBox(width: 8),
                if (_tripModeHasValue) IconButton(tooltip: '지우기', icon: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 20), onPressed: _clearTripMode),
              ]),
              if (_tripModeHasValue)
                Padding(padding: const EdgeInsets.only(top: 4), child: Text("✈ ${_trip.label}", key: const ValueKey('tripLabel'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.blueAccent, fontSize: 11))),
              const SizedBox(height: 12),
              // v1.19.0 사용자 지시 "액자타입 설정창에 추가하고 변경, 볼록한 렌즈 ON/OFF": 누르면 바로 적용
              Text("액자 종류 (끌면 영상 위치 이동)", style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final f in TripFrame.values)
                  _choiceChip(f.label, f.icon, ValueKey('tripFrame_${f.name}'), _trip.frame == f, () => _applyLook(frame: f)),
                if (_trip.pan != Offset.zero)
                  _choiceChip('영상 가운데로', Icons.center_focus_strong, const ValueKey('tripPanReset'), false, () => _applyLook(pan: Offset.zero)),
              ]),
              const SizedBox(height: 10),
              _switchRow("볼록 렌즈 (액자 유리)", _trip.lens, (val) => _applyLook(lens: val), key: const ValueKey('tripLensSwitch')),
              const SizedBox(height: 25),

              _buildSection("카운터 단축키 설정", [
                Expanded(child: GestureDetector(
                  onTap: () { FocusScope.of(context).unfocus(); _keyFocusNode.requestFocus(); },
                  child: KeyboardListener(
                    focusNode: _keyFocusNode,
                    onKeyEvent: (event) { if (event is KeyDownEvent) setState(() => _tempTargetKey = event.logicalKey); },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(5), border: Border.all(color: _keyFocusNode.hasFocus ? Colors.blueAccent : Colors.white10)),
                      child: Text(_tempTargetKey?.keyLabel ?? "미설정", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                    ),
                  ),
                )),
                const SizedBox(width: 10),
                _reflectBtn("키 반영", () => widget.onApply(newKey: _tempTargetKey)),
              ]),

              _switchRow("알람 소리 및 영상 음소거", _isAlarmOn, (val) { setState(() => _isAlarmOn = val); widget.onApply(newAlarm: val); }),
              const SizedBox(height: 10),
              // 2026-12-06: 켜 두면 끝장 리스트 🎯로 보낼 때 전체화면 집중모드 안내가 시작된다
              _switchRow("집중모드 (끝장 리스트 🎯 → 전체화면 안내)", _focusModeOn, (val) { setState(() => _focusModeOn = val); widget.onApply(newFocusMode: val); }, key: const ValueKey('focusModeSwitch')),
              const SizedBox(height: 10),
              // 2026-12-07: 몰입 화면 글 = 문서/FlowSettings/초집중문장.txt (빈 줄 = 다음 장)
              _buildSection("초집중문장 (집중모드 화면 글)", [const Expanded(child: FocusTextRow())]),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        const Text("Flow $appVersionLabel (빌드 $appBuild)", style: TextStyle(color: Colors.white38, fontSize: 11)),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("닫기", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold))),
      ],
    );
  }

  Widget _buildSection(String label, List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    Row(children: children),
    const SizedBox(height: 25),
  ]);

  Widget _switchRow(String label, bool value, ValueChanged<bool> onChanged, {Key? key}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(8)),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14))),
        Switch(key: key, value: value, onChanged: onChanged, activeThumbColor: Colors.greenAccent),
      ],
    ),
  );

  Widget _colon() => const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text(":", style: TextStyle(color: Colors.white54)));
  Widget _buildField(TextEditingController ctrl, String hint) => TextField(controller: ctrl, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 13), decoration: InputDecoration(hintText: hint, isDense: true, enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white12))));
  Widget _speedBtn(String label, double speed) => InkWell(onTap: () => setState(() => _playbackSpeed = speed), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: _playbackSpeed == speed ? Colors.blueAccent : Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(5), border: Border.all(color: _playbackSpeed == speed ? Colors.blueAccent : Colors.white10)), child: Text(label, style: TextStyle(color: _playbackSpeed == speed ? Colors.white : Colors.white54, fontSize: 11))));
  Widget _reflectBtn(String label, VoidCallback onPressed, {Key? key}) => ElevatedButton(key: key, onPressed: onPressed, style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent.withValues(alpha: 0.2), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10), elevation: 0, side: const BorderSide(color: Colors.blueAccent, width: 0.5)), child: Text(label, style: const TextStyle(fontSize: 11)));

  /// 파일을 골라 앱 폴더 bg_media에 복사하고 복사본 경로를 돌려준다 (취소면 null).
  Future<String?> _pickMediaFile(List<String> extensions) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: extensions);
    if (result == null || result.files.single.path == null) return null;
    String originalPath = result.files.single.path!;
    final directory = await getApplicationSupportDirectory();
    final bgFolder = Directory('${directory.path}/bg_media');
    if (!await bgFolder.exists()) await bgFolder.create(recursive: true);
    String newPath = '${bgFolder.path}/${p.basename(originalPath)}';
    await File(originalPath).copy(newPath);
    return newPath;
  }

  Future<void> _pickBgFile() async {
    final path = await _pickMediaFile(['mp4', 'mov', 'avi', 'jpg', 'jpeg', 'png']);
    if (path != null && mounted) setState(() => _bgVideoPath = path);
  }

  bool get _tripModeHasValue => _trip.mode == TripSource.url
      ? _trip.urls.isNotEmpty
      : (_trip.folder.isNotEmpty || _trip.files.isNotEmpty);

  /// 액자·렌즈·위치는 바로 적용한다. 아직 '반영'하지 않은 영상 목록은 섞지 않는다
  void _applyLook({TripFrame? frame, bool? lens, Offset? pan}) {
    setState(() => _trip = _trip.copyWith(frame: frame, lens: lens, pan: pan));
    _appliedTrip = _appliedTrip.copyWith(frame: frame, lens: lens, pan: pan);
    widget.onApply(newTrip: _appliedTrip);
  }

  Widget _tripModeChip(String label, TripSource mode, IconData icon, Key key) =>
      _choiceChip(label, icon, key, _trip.mode == mode, () => setState(() => _trip = _trip.copyWith(mode: mode)));

  Widget _choiceChip(String label, IconData icon, Key key, bool on, VoidCallback onTap) => ChoiceChip(
        key: key,
        avatar: Icon(icon, size: 16, color: on ? Colors.white : Colors.white54),
        label: Text(label, style: TextStyle(fontSize: 12, color: on ? Colors.white : Colors.white70)),
        selected: on,
        showCheckmark: false,
        selectedColor: Colors.blueAccent.withValues(alpha: 0.35),
        backgroundColor: Colors.white10,
        onSelected: (_) => onTap(),
      );

  /// 지금 모드의 목록만 지운다 (다른 모드 목록은 그대로)
  void _clearTripMode() => setState(() => _trip = _trip.mode == TripSource.url
      ? _trip.copyWith(urls: const [])
      : _trip.copyWith(folder: '', files: const []));

  /// '배경' 버튼: 고른 영상 목록을 앱에 적용·저장. URL 모드면 지금 URL을 멈추고 목록 첫 주소부터 다시 재생
  void _applyTrip() {
    widget.onApply(newTrip: _appliedTrip = _trip);
    if (_trip.mode == TripSource.url) widget.onRestartTrip?.call();
  }

  /// URL 창에서 '확인' → 바로 앱에 적용·저장한다 (v1.21.0 사용자 지시 "확인 버튼을 누르면 추가된 링크를 저장").
  /// 예전에는 설정 칸 값만 바뀌고 '여행배경 반영'을 따로 눌러야 저장돼, 설정을 그냥 닫으면 사라졌다.
  /// 아직 반영하지 않은 파일 목록은 섞지 않는다([_applyLook]과 같은 방식)
  Future<void> _editTripUrls() async {
    final urls = await UrlListDialog.show(context, _trip.urls);
    if (urls == null || !mounted) return;
    setState(() => _trip = _trip.copyWith(mode: TripSource.url, urls: urls));
    _appliedTrip = _appliedTrip.copyWith(mode: TripSource.url, urls: urls);
    widget.onApply(newTrip: _appliedTrip);
  }

  // 여러 파일을 고를 수 있다. 영상이 커서 복사하지 않고 원래 경로를 그대로 쓴다(폴더도 같음).
  Future<void> _pickTripFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowMultiple: true,
      allowedExtensions: [for (final e in TripBackground.videoExtensions) e.substring(1)],
    );
    final paths = result?.files.map((f) => f.path).whereType<String>().toList() ?? const <String>[];
    if (paths.isNotEmpty && mounted) setState(() => _trip = _trip.copyWith(mode: TripSource.file, folder: '', files: paths));
  }

  Future<void> _pickTripFolder() async {
    final dir = await FilePicker.platform.getDirectoryPath(dialogTitle: '여행배경 영상 폴더');
    if (dir != null && mounted) setState(() => _trip = _trip.copyWith(mode: TripSource.file, folder: dir, files: const []));
  }
}
