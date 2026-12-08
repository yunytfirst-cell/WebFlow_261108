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
              _buildSection("TripView 영상 (Trip 모드 창문 안)", [
                ElevatedButton.icon(key: const ValueKey('tripBgButton'), onPressed: _pickTripFiles, icon: const Icon(Icons.flight, size: 16), label: const Text("파일"), style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700])),
                const SizedBox(width: 8),
                ElevatedButton.icon(key: const ValueKey('tripFolderButton'), onPressed: _pickTripFolder, icon: const Icon(Icons.folder_open, size: 16), label: const Text("폴더"), style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700])),
                const SizedBox(width: 8),
                if (!_trip.isEmpty) IconButton(icon: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 20), onPressed: () => setState(() => _trip = TripBackground.none)),
                const Spacer(),
                _reflectBtn("여행배경 반영", () => widget.onApply(newTrip: _trip)),
              ]),
              if (!_trip.isEmpty)
                Padding(padding: const EdgeInsets.only(top: 0, bottom: 15), child: Text("✈ ${_trip.label}", key: const ValueKey('tripLabel'), style: const TextStyle(color: Colors.blueAccent, fontSize: 11))),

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
  Widget _reflectBtn(String label, VoidCallback onPressed) => ElevatedButton(onPressed: onPressed, style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent.withValues(alpha: 0.2), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10), elevation: 0, side: const BorderSide(color: Colors.blueAccent, width: 0.5)), child: Text(label, style: const TextStyle(fontSize: 11)));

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

  // 여러 파일을 고를 수 있다. 영상이 커서 복사하지 않고 원래 경로를 그대로 쓴다(폴더도 같음).
  Future<void> _pickTripFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowMultiple: true,
      allowedExtensions: [for (final e in TripBackground.videoExtensions) e.substring(1)],
    );
    final paths = result?.files.map((f) => f.path).whereType<String>().toList() ?? const <String>[];
    if (paths.isNotEmpty && mounted) setState(() => _trip = TripBackground(files: paths));
  }

  Future<void> _pickTripFolder() async {
    final dir = await FilePicker.platform.getDirectoryPath(dialogTitle: '여행배경 영상 폴더');
    if (dir != null && mounted) setState(() => _trip = TripBackground(folder: dir));
  }
}
