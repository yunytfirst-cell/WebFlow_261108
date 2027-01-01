import 'package:flutter/material.dart';
import 'package:webview_windows/webview_windows.dart';
import '../../engine/trip_url_scripts.dart';

/// 설정 'TripView 영상'의 URL 버튼 → 'URL 링크 추가' 창 (v1.18.0, 2026-12-09 사용자 지시
/// "url이 열리면 url 링크 추가 창이 뜨고, 위에서 밑으로 순서대로 작성하면 위에서부터 순서대로 재생, 연속 재생").
/// 한 줄에 주소 하나. 빈 줄·#으로 시작하는 줄은 건너뛴다. '확인' → 주소 목록(위→아래), '취소' → null.
/// '유튜브 로그인' 버튼: Flow의 WebView2는 로그인 정보를 따로 저장해서 처음 한 번 로그인해야 유튜브가 재생된다.
class UrlListDialog extends StatefulWidget {
  final List<String> initialUrls;
  const UrlListDialog({super.key, this.initialUrls = const []});

  static Future<List<String>?> show(
    BuildContext context,
    List<String> initialUrls,
  ) => showDialog<List<String>>(
    context: context,
    builder: (_) => UrlListDialog(initialUrls: initialUrls),
  );

  /// 로그인 페이지 (로그인 뒤 유튜브로 돌아감)
  static const String loginUrl =
      'https://accounts.google.com/ServiceLogin?service=youtube&continue=https://www.youtube.com/';

  @override
  State<UrlListDialog> createState() => _UrlListDialogState();
}

class _UrlListDialogState extends State<UrlListDialog> {
  late final _text = TextEditingController(
    text: widget.initialUrls.join('\n'),
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  int get _count => TripUrlScripts.parseLines(_text.text).length;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E1E),
      title: const Text(
        'URL 링크 추가',
        style: TextStyle(color: Colors.white, fontSize: 16),
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '한 줄에 주소 하나씩 — 위에서부터 차례로 재생하고, 마지막 뒤에는 처음으로 돌아갑니다.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('tripUrlText'),
              controller: _text,
              autofocus: true,
              minLines: 6,
              maxLines: 12,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                hintText:
                    'https://www.youtube.com/watch?v=...\nhttps://youtu.be/...\nhttps://.../video.mp4',
                hintStyle: TextStyle(color: Colors.white38, fontSize: 12),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '주소 $_count개',
              key: const ValueKey('tripUrlCount'),
              style: const TextStyle(color: Colors.blueAccent, fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          key: const ValueKey('tripUrlLogin'),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const _LoginDialog(),
          ),
          icon: const Icon(Icons.login, size: 16),
          label: const Text('유튜브 로그인'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        ElevatedButton(
          key: const ValueKey('tripUrlOk'),
          onPressed: () =>
              Navigator.pop(context, TripUrlScripts.parseLines(_text.text)),
          child: const Text('확인'),
        ),
      ],
    );
  }
}

/// 큰 창에 로그인 페이지를 연다. 로그인은 WebView2 저장 폴더에 남아 Trip 창문에서도 쓰인다.
class _LoginDialog extends StatefulWidget {
  const _LoginDialog();

  @override
  State<_LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<_LoginDialog> {
  final _controller = WebviewController();
  bool _ready = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _controller.initialize();
      await _controller.loadUrl(UrlListDialog.loginUrl);
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'WebView2를 열 수 없습니다: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: SizedBox(
        width: size.width * 0.8,
        height: size.height * 0.85,
        child: Column(
          children: [
            Row(
              children: [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('유튜브 로그인 — 로그인을 마치면 닫기'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: '닫기',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Expanded(
              child: _error.isNotEmpty
                  ? Center(child: Text(_error))
                  : _ready
                  ? Webview(_controller)
                  : const Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      ),
    );
  }
}
