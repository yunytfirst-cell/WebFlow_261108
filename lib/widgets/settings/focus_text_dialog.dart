import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../services/external_app.dart';
import '../../services/focus_text_settings.dart';
import '../focus_mode/focus_mode_steps.dart';

/// 설정 '초집중문장' 줄: [문장 편집] [폴더 열기] (2026-12-07).
class FocusTextRow extends StatelessWidget {
  const FocusTextRow({super.key});

  static Future<void> openFolder() async {
    final dir = await FocusTextSettings.folder();
    await FocusTextSettings.loadText(); // 파일이 없으면 기본 글로 만들어 둔다
    await ExternalApp.open('explorer.exe', [dir.path.replaceAll('/', '\\')]);
  }

  @override
  Widget build(BuildContext context) {
    final style = ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700]);
    return Row(children: [
      ElevatedButton.icon(
        key: const ValueKey('focusTextEditButton'),
        onPressed: () => showDialog(context: context, builder: (_) => const FocusTextDialog()),
        icon: const Icon(Icons.edit_note, size: 16),
        label: const Text('문장 편집'),
        style: style,
      ),
      const SizedBox(width: 8),
      ElevatedButton.icon(
        onPressed: openFolder,
        icon: const Icon(Icons.folder_open, size: 16),
        label: const Text('폴더 열기'),
        style: style,
      ),
      const SizedBox(width: 8),
      const Flexible(
        child: Text('📄 ${FocusTextSettings.fileName}',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.blueAccent, fontSize: 11)),
      ),
    ]);
  }
}

/// 초집중문장 편집 창. 빈 줄 = 다음 장. 저장하면 txt 파일에 쓴다.
class FocusTextDialog extends StatefulWidget {
  const FocusTextDialog({super.key});

  /// 창 폭 = 화면 폭 비율 (최대값 제한).
  static const double widthRatio = 0.8;
  static const double maxWidth = 560;
  static const double heightRatio = 0.55;

  @override
  State<FocusTextDialog> createState() => _FocusTextDialogState();
}

class _FocusTextDialogState extends State<FocusTextDialog> {
  final TextEditingController _ctrl = TextEditingController();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    FocusTextSettings.loadText().then((t) {
      if (!mounted) return;
      setState(() {
        _ctrl.text = t;
        _loaded = true;
      });
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await FocusTextSettings.saveText(_ctrl.text);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final count = FocusTextSettings.parse(_ctrl.text).length;
    return AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Text('초집중문장 편집',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      content: SizedBox(
        width: math.min(size.width * FocusTextDialog.widthRatio, FocusTextDialog.maxWidth),
        height: size.height * FocusTextDialog.heightRatio,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('빈 줄 = 다음 장 · 지금 $count장',
              style: const TextStyle(color: Colors.grey, fontSize: 11)),
          const SizedBox(height: 8),
          Expanded(
            child: TextField(
              key: const ValueKey('focusTextField'),
              controller: _ctrl,
              enabled: _loaded,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
              decoration: const InputDecoration(
                filled: true,
                fillColor: Colors.black,
                border: OutlineInputBorder(),
              ),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() => _ctrl.text = FocusTextSettings.format(focusModeSteps)),
          child: const Text('기본 문장으로', style: TextStyle(color: Colors.white54)),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소', style: TextStyle(color: Colors.white54))),
        TextButton(
          key: const ValueKey('focusTextSave'),
          onPressed: _loaded ? _save : null,
          child: const Text('저장', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
