import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:webview_windows/webview_windows.dart';
import '../widgets/modes/trip_window.dart' show TripWindow;
import 'glass_dock.dart';
import 'trip_url_scripts.dart';

/// Trip 모드 창문 안에 URL 영상(유튜브 시청 페이지·영상 파일 주소·웹페이지)을 재생한다 (v1.18.0).
/// 파일 재생(TripWindow·video_player)과 코드가 완전히 따로다 — 액자 그림·유리 모양 수치만 TripWindow 것을 쓴다.
/// - WebView2(webview_windows)로 페이지를 열고 [TripUrlScripts.coverScript]로 영상 하나만 창 가득 남긴다.
/// - 광고는 [TripUrlScripts.autoSkipScript]가 자동으로 넘긴다.
/// - [urls]를 위에서부터 차례로, 끝나면 다음 주소, 마지막 뒤에는 처음으로 (1개면 반복).
/// - [playing]이 false면(Flow 타이머 정지) 그 자리에서 멈춘다.
/// - 액자 오른쪽 아래 유리 버튼 묶음(AD · + · − · 소리, 물방울 펼치기)은 이 모드에만 있다.
class TripUrlWindow extends StatefulWidget {
  final List<String> urls;
  final double width;
  final bool playing;

  const TripUrlWindow({
    super.key,
    required this.urls,
    required this.width,
    this.playing = true,
  });

  /// 유리 버튼 묶음 자리 (액자 그림 대비, v1.18.2 사용자 지시 "액자의 타원 부분에 아이콘", 선택 "오른쪽 테두리 홈 가운데, 곡선 따라").
  /// 액자 PNG를 재 보니 오른쪽 테두리(유리 끝 0.83 ~ 바깥 밝은 줄 0.92)의 가운데가 높이 0.50~0.70에서 0.88~0.87이고,
  /// 0.70 아래로는 둥글게 안으로 들어간다(0.80에서 0.83). → AD 가운데를 곧은 구간 끝(높이 [dockAnchorYRatio])에 두고
  /// 위로 펼쳐지는 캡슐도 홈(가장 어두운 곳, 0.50~0.70에서 0.91~0.90) 가운데([dockCenterXRatio])를 지나게 한다 — 0.876(고리 가운데)은 유리 끝을 덮었다. (예전 bottom 0.12는 AD가 곡선 밖으로 나갔다)
  static const double dockCenterXRatio = 0.90, dockAnchorYRatio = 0.70;

  /// 상태 확인 간격 (AD 표시·다음 주소로 넘기기)
  static const Duration probeInterval = Duration(seconds: 1);

  @override
  State<TripUrlWindow> createState() => _TripUrlWindowState();
}

class _TripUrlWindowState extends State<TripUrlWindow> {
  final _controller = WebviewController();
  StreamSubscription<LoadingState>? _loadSub;
  Timer? _probe;
  bool _ready = false;
  bool _failed = false;
  int _index = 0;
  double _zoom = 1.0;
  bool _sound = false;
  bool _adShowing = false;
  bool _dockOpen = false;
  bool _advancing = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _controller.initialize();
      await _controller.setBackgroundColor(Colors.black);
      await _controller.setPopupWindowPolicy(WebviewPopupWindowPolicy.deny);
      _loadSub = _controller.loadingState.listen((s) {
        if (s == LoadingState.navigationCompleted) _applyScripts();
      });
      _probe = Timer.periodic(TripUrlWindow.probeInterval, (_) => _check());
      if (!mounted) return;
      setState(() => _ready = true);
      await _open();
    } catch (e) {
      debugPrint('Trip URL WebView2 시작 실패: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _open() async {
    if (!_ready || widget.urls.isEmpty) return;
    _index = _index.clamp(0, widget.urls.length - 1);
    switch (TripUrlScripts.resolve(widget.urls[_index])) {
      case DirectVideo(:final html):
        await _controller.loadStringContent(html);
      case WebPage(:final url):
        await _controller.loadUrl(url);
    }
  }

  Future<void> _run(String script) async {
    try {
      await _controller.executeScript(script);
    } catch (_) {}
  }

  Future<void> _applyScripts() async {
    await _run(TripUrlScripts.loopScript(widget.urls.length == 1));
    await _run(TripUrlScripts.pauseScript(!widget.playing));
    await _run(TripUrlScripts.autoSkipScript);
    await _run(TripUrlScripts.coverScript);
    await _run(TripUrlScripts.zoomScript(_zoom));
    await _run(TripUrlScripts.soundScript(_sound));
    _advancing = false;
  }

  Future<void> _check() async {
    if (!_ready || !mounted) return;
    String state;
    try {
      state = '${await _controller.executeScript(TripUrlScripts.stateScript)}';
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final ad = state == 'AD';
    if (ad != _adShowing) setState(() => _adShowing = ad);
    if (state == 'END' && widget.urls.length > 1 && !_advancing) {
      _advancing = true;
      _index = (_index + 1) % widget.urls.length;
      await _open();
    }
  }

  @override
  void didUpdateWidget(TripUrlWindow old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.urls, widget.urls)) {
      _index = 0;
      _open();
    } else if (old.playing != widget.playing) {
      _run(TripUrlScripts.pauseScript(!widget.playing));
    }
  }

  @override
  void dispose() {
    _probe?.cancel();
    _loadSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _setZoom(double z) async {
    setState(() => _zoom = z);
    await _run(TripUrlScripts.zoomScript(z));
  }

  Future<void> _toggleSound() async {
    setState(() => _sound = !_sound);
    await _run(TripUrlScripts.soundScript(_sound));
  }

  Widget _dock(double size) {
    return GlassDock(
      size: size,
      expanded: _dockOpen,
      anchor: GlassDockItem(
        key: const ValueKey('tripUrlAd'),
        tooltip: _adShowing
            ? '광고 중 — 자동 건너뛰기 (눌러서 바로 건너뛰기)'
            : (_dockOpen ? '접기' : '펼치기 (확대·축소·소리)'),
        bright: _adShowing,
        onTap: _adShowing
            ? () => _run(TripUrlScripts.skipClick)
            : () => setState(() => _dockOpen = !_dockOpen),
        icon: const Text('AD'),
      ),
      items: [
        GlassDockItem(
          key: const ValueKey('tripUrlZoomIn'),
          tooltip: '확대 ${(_zoom * 100).round()}%',
          onTap: _zoom >= TripUrlScripts.maxZoom
              ? null
              : () => _setZoom(TripUrlScripts.nextZoom(_zoom, true)),
          icon: const Icon(Icons.add),
        ),
        GlassDockItem(
          key: const ValueKey('tripUrlZoomOut'),
          tooltip: '축소 ${(_zoom * 100).round()}%',
          onTap: _zoom <= TripUrlScripts.minZoom
              ? null
              : () => _setZoom(TripUrlScripts.nextZoom(_zoom, false)),
          icon: const Icon(Icons.remove),
        ),
        GlassDockItem(
          key: const ValueKey('tripUrlSound'),
          tooltip: _sound ? '소리 끄기' : '소리 켜기',
          bright: _sound,
          onTap: _toggleSound,
          icon: Icon(_sound ? Icons.volume_up : Icons.volume_off),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w / TripWindow.aspectRatio;
    final btn = GlassDock.sizeFor(MediaQuery.sizeOf(context));
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. 유리 모양으로 자른 웹 화면 — 누름은 받지 않고(카운트는 액자가 받음) 화면만 보인다
          ClipPath(
            clipper: _GlassClipper(),
            child: IgnorePointer(
              child: _ready && !_failed
                  ? Webview(_controller)
                  : const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: TripWindow.skyColors,
                          stops: TripWindow.skyStops,
                        ),
                      ),
                    ),
            ),
          ),
          // 2. 액자 (유리 부분은 투명). 그림이 영역 전체라 누르면 Trip 모드 카운트가 오른다
          Image.asset(TripWindow.frameAsset, fit: BoxFit.fill),
          // 3. 오른쪽 아래 테두리 위 유리 버튼 묶음 (부모 영역 안에 둔다 — 밖이면 눌리지 않음)
          Positioned(
            left: w * TripUrlWindow.dockCenterXRatio - btn / 2,
            bottom: h * (1 - TripUrlWindow.dockAnchorYRatio) - btn / 2,
            child: _dock(btn),
          ),
        ],
      ),
    );
  }
}

class _GlassClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => TripWindow.glassPath(size.width);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
