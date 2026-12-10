import 'dart:async';
import 'dart:math' as math;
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

  /// 유리 버튼 묶음 보이기 (v1.18.4: 묶음은 위층 OverlayPortal이라 집중모드 화면보다 위에 그려진다 →
  /// 사용자 지적 "집중모드에서 AD 버튼이 보이고 동작한다" → 집중모드 중에는 portal을 숨긴다)
  final bool showDock;

  const TripUrlWindow({
    super.key,
    required this.urls,
    required this.width,
    this.playing = true,
    this.showDock = true,
  });

  /// 유리 버튼 묶음 원호 (v1.18.3 사용자 시안 ②, 모두 액자 폭 대비). 사용자 화면 캡처(액자 376px)에서 잰 값:
  /// 액자 오른쪽 아래 곡선 홈의 원 중심 (0.529, 0.771)·반지름 0.388([dockClosedRadius]) —
  /// 접힌 AD는 화살표 1이 가리킨 40°. 펼친 바는 사용자가 빨갛게 표시한 액자 바깥 오른쪽 아래
  /// (반지름 0.515, 36°)로 옮겨 가며 원호를 따라 위·아래로 펼쳐진다.
  static const double dockArcCenterX = 0.529, dockArcCenterY = 0.771;
  static const double dockClosedRadius = 0.388, dockClosedDegrees = 40;
  static const double dockOpenRadius = 0.515, dockOpenDegrees = 36;

  /// 펼친 바가 액자 밖으로 나가도 눌리게 그리는 영역 (액자 크기 대비, 위층 OverlayPortal)
  static const double dockAreaScale = 1.3;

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
  final _dockLink = LayerLink();
  final _dockPortal = OverlayPortalController()..show();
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

  Widget _dock(double size, double w, double h) {
    const deg = math.pi / 180;
    return GlassDock(
      size: size,
      area: Size(w, h) * TripUrlWindow.dockAreaScale,
      arc: DockArc(
        center: Offset(
          w * TripUrlWindow.dockArcCenterX,
          w * TripUrlWindow.dockArcCenterY,
        ),
        closedRadius: w * TripUrlWindow.dockClosedRadius,
        closedAngle: TripUrlWindow.dockClosedDegrees * deg,
        openRadius: w * TripUrlWindow.dockOpenRadius,
        openAngle: TripUrlWindow.dockOpenDegrees * deg,
      ),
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
      // 위→아래 AD · 소리 · − · + (시안 ②)
      items: [
        GlassDockItem(
          key: const ValueKey('tripUrlSound'),
          tooltip: _sound ? '소리 끄기' : '소리 켜기',
          bright: _sound,
          onTap: _toggleSound,
          icon: Icon(_sound ? Icons.volume_up : Icons.volume_off),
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
          key: const ValueKey('tripUrlZoomIn'),
          tooltip: '확대 ${(_zoom * 100).round()}%',
          onTap: _zoom >= TripUrlScripts.maxZoom
              ? null
              : () => _setZoom(TripUrlScripts.nextZoom(_zoom, true)),
          icon: const Icon(Icons.add),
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
          // 3. 오른쪽 아래 곡선 홈의 유리 버튼 묶음 — 펼치면 액자 밖으로 나가므로 위층(OverlayPortal)에
          //    그리고 액자 자리에 붙여 둔다(부모 영역 밖 위젯은 눌리지 않음)
          CompositedTransformTarget(
            link: _dockLink,
            child: OverlayPortal(
              controller: _dockPortal,
              overlayChildBuilder: (context) => !widget.showDock
                  ? const SizedBox.shrink()
                  : Align(
                      alignment: Alignment.topLeft,
                      child: CompositedTransformFollower(
                        link: _dockLink,
                        showWhenUnlinked: false,
                        child: _dock(btn, w, h),
                      ),
                    ),
            ),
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
